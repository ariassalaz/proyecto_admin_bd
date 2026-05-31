#!/usr/bin/env python3
# ha_test.py — Script de prueba de alta disponibilidad
# Inserta 1 registro por segundo via HAProxy y lee desde réplicas
# Demuestra balanceo de carga y failover automático en vivo

import psycopg2, time, datetime

WRITE_DSN = "host=198.71.49.2 port=5000 dbname=mi_app user=postgres password=Super_b2110c34b24a"
READ_DSN  = "host=198.71.49.2 port=5433 dbname=mi_app user=postgres password=Super_b2110c34b24a"

def get_node(conn):
    cur = conn.cursor()
    cur.execute("SELECT inet_server_addr(), pg_is_in_recovery();")
    addr, replica = cur.fetchone()
    cur.close()
    return addr, "REPLICA" if replica else "LEADER"

counter = 0
print("=== Test HA — PostgreSQL 16 + Patroni ===")
print("WRITE:5000 → Leader | READ:5433 → Replica")
print("Ctrl+C para detener\n")

while True:
    try:
        counter += 1
        ts = datetime.datetime.now().strftime("%H:%M:%S")

        wconn = psycopg2.connect(WRITE_DSN)
        wconn.autocommit = True
        waddr, wrole = get_node(wconn)
        wcur = wconn.cursor()
        wcur.execute("INSERT INTO usuarios (nombre, email) VALUES (%s, %s)",
            (f"HA_Test_{counter}", f"ha_{counter}@test.com"))
        wcur.close()
        wconn.close()

        rconn = psycopg2.connect(READ_DSN)
        raddr, rrole = get_node(rconn)
        rcur = rconn.cursor()
        rcur.execute("SELECT COUNT(*) FROM usuarios;")
        total = rcur.fetchone()[0]
        rcur.close()
        rconn.close()

        print(f"[{ts}] #{counter:04d} | WRITE→{waddr}({wrole}) | READ→{raddr}({rrole}) | Total:{total}")

    except Exception as e:
        print(f"[{datetime.datetime.now().strftime('%H:%M:%S')}] ERROR: {e}")

    time.sleep(1)