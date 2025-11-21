import streamlit as st
import mysql.connector
import pandas as pd
import plotly.express as px
from datetime import datetime

# ==========================
# DATABASE CONNECTION
# ==========================
def get_connection():
    return mysql.connector.connect(
        host="localhost",
        user="root",     # <-- fill in
        password="Yuvika@21", # <-- fill in
        database="bms"
    )

# ==========================
# PAGE CONFIG & CUSTOM STYLE
# ==========================
st.set_page_config(page_title="Battery Management System", layout="wide", page_icon="🔋")

# Custom CSS (tech neon green theme)
st.markdown("""
<style>
body {
    background-color: #0e1117;
    color: #39ff14;
}
[data-testid="stSidebar"] {
    background-color: #000000;
}
h1, h2, h3, h4 {
    color: #39ff14 !important;
}
.stButton>button {
    background-color: #39ff14 !important;
    color: black !important;
    border-radius: 10px !important;
    font-weight: bold !important;
}
.stDataFrame, .stTextInput>div>div>input, .stSelectbox>div>div>select {
    background-color: #1a1a1a !important;
    color: #39ff14 !important;
    border: 1px solid #39ff14 !important;
}
</style>
""", unsafe_allow_html=True)

# ==========================
# SIDEBAR NAVIGATION
# ==========================
st.sidebar.title(" BMS Dashboard")
menu = st.sidebar.radio("Navigate",
                        [" Dashboard",
                         " Add Battery",
                         " View Batteries",
                         " Add Sensor Reading",
                         " System Alerts",
                         " Analytics"])

# ==========================
# DASHBOARD
# ==========================
if menu == " Dashboard":
    st.title(" Battery Management System")

    try:
        conn = get_connection()
        df_batt = pd.read_sql("SELECT * FROM Battery", conn)
        df_alerts = pd.read_sql("SELECT * FROM SystemAlert", conn)
        conn.close()

        col1, col2, col3 = st.columns(3)
        col1.metric(" Total Batteries", len(df_batt))
        col2.metric(" Active Alerts", len(df_alerts))
        col3.metric(" Average Health", f"{df_batt['BatteryHealth'].mean():.2f}%")

        st.subheader("Current Battery Overview")
        st.dataframe(df_batt)

    except Exception as e:
        st.error(f"Error connecting to database: {e}")

# ==========================
# ADD BATTERY
# ==========================
elif menu == " Add Battery":
    st.title(" Add New Battery")

    chemistry = st.text_input("Chemistry")
    voltage = st.number_input("Voltage", min_value=0.0)
    capacity = st.number_input("Capacity", min_value=0.0)
    status = st.selectbox("Status", ["IN_SERVICE", "FAULTED", "RETIRED", "MAINTENANCE"])
    health = st.slider("Battery Health (%)", 0, 100, 100)

    if st.button("Add Battery"):
        try:
            conn = get_connection()
            cur = conn.cursor()
            cur.execute(
                "INSERT INTO Battery (Chemistry, Voltage, Capacity, Status, BatteryHealth) VALUES (%s,%s,%s,%s,%s)",
                (chemistry, voltage, capacity, status, health)
            )
            conn.commit()
            conn.close()
            st.success("Battery added successfully!")
        except Exception as e:
            st.error(f"Error: {e}")

# ==========================
# VIEW BATTERIES
# ==========================
elif menu == " View Batteries":
    st.title(" Manage Batteries")

    try:
        conn = get_connection()
        df = pd.read_sql("SELECT * FROM Battery", conn)

        if df.empty:
            st.info("No batteries found in the system.")
        else:
            st.dataframe(df)

            st.subheader(" Delete a Battery")
            # Select battery ID to delete
            battery_ids = df["Battery_ID"].tolist()
            selected_battery = st.selectbox("Select Battery ID to delete", battery_ids)

            if st.button("Delete Selected Battery"):
                with conn.cursor() as cur:
                    cur.execute("DELETE FROM Battery WHERE Battery_ID = %s", (selected_battery,))
                    conn.commit()
                st.success(f" Battery {selected_battery} and all its linked data were deleted successfully!")
                st.info("This deletion cascades to SensorReading, SystemAlert, LoadDevice, and Events automatically.")
        conn.close()

    except Exception as e:
        st.error(f"Error loading or deleting data: {e}")

# ==========================
# ADD SENSOR READING
# ==========================
elif menu == " Add Sensor Reading":
    st.title(" Add Sensor Reading")

    try:
        conn = get_connection()
        cur = conn.cursor()
        cur.execute("SELECT Battery_ID FROM Battery")
        battery_ids = [row[0] for row in cur.fetchall()]
        conn.close()

        batt_id = st.selectbox("Battery ID", battery_ids)
        temperature = st.number_input("Temperature (°C)", min_value=0.0)
        voltage = st.number_input("Voltage (V)", min_value=0.0)
        current = st.number_input("Current (A)", min_value=0.0)

        if st.button("Add Reading"):
            conn = get_connection()
            cur = conn.cursor()
            cur.execute(
                "INSERT INTO SensorReading (Battery_ID, Temperature, Voltage, Current, Timestamp) VALUES (%s,%s,%s,%s,NOW())",
                (batt_id, temperature, voltage, current)
            )
            conn.commit()
            conn.close()
            st.success(" Reading added successfully!")
            st.info("If temperature > 45°C, a CRITICAL alert is automatically generated by the trigger.")

    except Exception as e:
        st.error(f"Error: {e}")

# ==========================
# SYSTEM ALERTS
# ==========================
elif menu == " System Alerts":
    st.title(" System Alerts")

    try:
        conn = get_connection()
        df = pd.read_sql("SELECT * FROM SystemAlert ORDER BY Timestamp DESC", conn)
        conn.close()

        st.dataframe(df)
        if len(df) > 0:
            st.info(f"Showing {len(df)} alerts from SystemAlert table.")
        else:
            st.success(" No active alerts.")
    except Exception as e:
        st.error(f"Error loading alerts: {e}")

# ==========================
# ANALYTICS
# ==========================
elif menu == " Analytics":
    st.title(" Analytics Dashboard")

    try:
        conn = get_connection()
        df = pd.read_sql("SELECT Battery_ID, Temperature, Timestamp FROM SensorReading", conn)
        conn.close()

        if not df.empty:
            avg_temp = df.groupby("Battery_ID")["Temperature"].mean().reset_index()
            fig = px.bar(avg_temp, x="Battery_ID", y="Temperature",
                         title="Average Temperature per Battery",
                         color_discrete_sequence=["#39ff14"])
            st.plotly_chart(fig, use_container_width=True)
        else:
            st.info("No sensor data available yet.")

    except Exception as e:
        st.error(f"Error fetching analytics: {e}")
