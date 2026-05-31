#!/bin/bash
# =============================================================================
#  install_patroni_node3.sh
#  Instalacion automatizada de PostgreSQL 16 + Patroni — Nodo 3
#  IONOS VPS S+ | Ubuntu 24.04 LTS | x86_64
#
#  Cluster existente:
#    Nodo 1: 74.208.29.223 (patroni-node1)
#    Nodo 2: 74.208.29.225 (patroni-node2)
#    Nodo 3: 198.71.49.2   (patroni-node3) <-- este script
#
#  Uso: bash install_patroni_node3.sh
# =============================================================================

set -euo pipefail

# Colores
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; BOLD='\033[1m'; RESET='\033[0m'

log()  { echo -e "${GREEN}[OK]${RESET}  $*"; }
info() { echo -e "${CYAN}[INFO]${RESET} $*"; }
warn() { echo -e "${YELLOW}[WARN]${RESET} $*"; }
err()  { echo -e "${RED}[ERR]${RESET}  $*" >&2; exit 1; }
step() {
  echo -e "\n${BOLD}${CYAN}══════════════════════════════════════════${RESET}"
  echo -e "${BOLD}  $*${RESET}"
  echo -e "${BOLD}${CYAN}══════════════════════════════════════════${RESET}"
}

[[ $EUID -ne 0 ]] && err "Ejecutar como root: sudo bash $0"

# Variables
NODE1_IP="74.208.29.223"
NODE2_IP="74.208.29.225"
NODE3_IP="198.71.49.2"
MY_IP="$NODE3_IP"
MY_HOSTNAME="patroni-node3"
ETCD_NAME="etcd-node3"
CLUSTER_NAME="pg-ha-cluster"
PG_VERSION="16"
SUPER_PASS="Super_b2110c34b24a"
REPL_PASS="Repl_ba292e749fcf"
PG_DATA_DIR="/var/lib/postgresql/${PG_VERSION}/main"
PATRONI_CONFIG_DIR="/etc/patroni"
PATRONI_LOG_DIR="/var/log/patroni"
ETCD_DATA_DIR="/var/lib/etcd"

echo -e "\n${BOLD}╔══════════════════════════════════════════════════╗${RESET}"
echo -e "${BOLD}║   PostgreSQL 16 + Patroni — Instalacion Nodo 3   ║${RESET}"
echo -e "${BOLD}╚══════════════════════════════════════════════════╝${RESET}"
echo -e "  Hostname : ${CYAN}${MY_HOSTNAME}${RESET}"
echo -e "  IP       : ${CYAN}${MY_IP}${RESET}"
echo -e "  Cluster  : ${CYAN}${CLUSTER_NAME}${RESET}\n"

read -rp "Continuar con la instalacion? [s/N]: " CONFIRM
[[ "${CONFIRM,,}" != "s" ]] && { info "Cancelado."; exit 0; }

# ── PASO 1: Hostname y hosts ──────────────────────────────────────────────────
step "PASO 1/6 — Hostname y /etc/hosts"
hostnamectl set-hostname "$MY_HOSTNAME"
sed -i '/patroni-node/d' /etc/hosts
cat >> /etc/hosts <<EOF

# Cluster Patroni HA
${NODE1_IP}  patroni-node1
${NODE2_IP}  patroni-node2
${NODE3_IP}  patroni-node3
EOF
log "Hostname y hosts configurados"

# ── PASO 2: Dependencias ──────────────────────────────────────────────────────
step "PASO 2/6 — Dependencias del sistema"
apt-get update -y
DEBIAN_FRONTEND=noninteractive apt-get upgrade -y
DEBIAN_FRONTEND=noninteractive apt-get install -y \
  curl wget gnupg2 lsb-release ca-certificates \
  software-properties-common apt-transport-https \
  python3 python3-pip python3-dev python3-venv \
  libpq-dev gcc make ufw
log "Dependencias instaladas"

# ── PASO 3: etcd manual (no esta en repos Ubuntu 24.04) ──────────────────────
step "PASO 3/6 — etcd 3.5.12"
ETCD_VER="v3.5.12"
if ! command -v etcd &>/dev/null; then
  curl -L "https://github.com/etcd-io/etcd/releases/download/${ETCD_VER}/etcd-${ETCD_VER}-linux-amd64.tar.gz" \
    -o /tmp/etcd.tar.gz
  tar xzf /tmp/etcd.tar.gz -C /tmp/
  mv /tmp/etcd-${ETCD_VER}-linux-amd64/etcd /usr/local/bin/
  mv /tmp/etcd-${ETCD_VER}-linux-amd64/etcdctl /usr/local/bin/
fi
log "etcd $(etcd --version | head -1)"

# ── PASO 4: PostgreSQL 16 + pgaudit + Patroni ─────────────────────────────────
step "PASO 4/6 — PostgreSQL 16 + pgaudit + Patroni"
install -d /usr/share/postgresql-common/pgdg
curl -fsSL https://www.postgresql.org/media/keys/ACCC4CF8.asc \
  | gpg --dearmor -o /usr/share/postgresql-common/pgdg/apt.postgresql.org.gpg
echo "deb [signed-by=/usr/share/postgresql-common/pgdg/apt.postgresql.org.gpg] \
https://apt.postgresql.org/pub/repos/apt $(lsb_release -cs)-pgdg main" \
  > /etc/apt/sources.list.d/pgdg.list
apt-get update -y
DEBIAN_FRONTEND=noninteractive apt-get install -y \
  "postgresql-${PG_VERSION}" \
  "postgresql-client-${PG_VERSION}" \
  "postgresql-server-dev-${PG_VERSION}" \
  "postgresql-${PG_VERSION}-pgaudit"

systemctl stop postgresql || true
systemctl disable postgresql || true

pip3 install patroni[etcd3] psycopg2-binary python-etcd --break-system-packages
PATRONI_BIN=$(which patroni 2>/dev/null || find /usr/local/bin -name "patroni" | head -1)
[[ -z "$PATRONI_BIN" ]] && err "No se encontro el binario de patroni"
log "Patroni instalado en: ${PATRONI_BIN}"

# ── PASO 5: Directorios y configuracion ───────────────────────────────────────
step "PASO 5/6 — Configuracion de directorios y servicios"

mkdir -p "$PATRONI_CONFIG_DIR" "$PATRONI_LOG_DIR" "$ETCD_DATA_DIR"
mkdir -p /var/log/dbmaintenance
chown -R postgres:postgres "$PATRONI_LOG_DIR"
rm -rf "$PG_DATA_DIR"
mkdir -p "$PG_DATA_DIR"
chown postgres:postgres "$PG_DATA_DIR"
chmod 700 "$PG_DATA_DIR"
mkdir -p /var/run/postgresql
chown postgres:postgres /var/run/postgresql
chmod 775 /var/run/postgresql

# Directorios de tablespaces
mkdir -p /data1/pg_data /data1/pg_wal /data3/indices
mkdir -p /data2/historico /data2/backup
chown -R postgres:postgres /data1 /data2 /data3

# Servicio etcd — nodo 3 se une al cluster existente
# IMPORTANTE: initial-cluster-state=existing porque el cluster ya existe
cat > /etc/systemd/system/etcd.service <<EOF
[Unit]
Description=etcd — Distributed Reliable Key-Value Store
After=network.target network-online.target
Wants=network-online.target

[Service]
Type=notify
User=root
ExecStart=/usr/local/bin/etcd \\
  --name=${ETCD_NAME} \\
  --data-dir=${ETCD_DATA_DIR} \\
  --listen-client-urls=http://${MY_IP}:2379,http://127.0.0.1:2379 \\
  --advertise-client-urls=http://${MY_IP}:2379 \\
  --listen-peer-urls=http://${MY_IP}:2380 \\
  --initial-advertise-peer-urls=http://${MY_IP}:2380 \\
  --initial-cluster=etcd-node1=http://${NODE1_IP}:2380,etcd-node2=http://${NODE2_IP}:2380,etcd-node3=http://${MY_IP}:2380 \\
  --initial-cluster-state=existing \\
  --initial-cluster-token=pg-ha-cluster-etcd \\
  --heartbeat-interval=100 \\
  --election-timeout=1000
Restart=on-failure
RestartSec=5
LimitNOFILE=65536

[Install]
WantedBy=multi-user.target
EOF

# Patroni — configuracion nodo 3
cat > "${PATRONI_CONFIG_DIR}/patroni.yml" <<EOF
scope: ${CLUSTER_NAME}
namespace: /db/
name: ${MY_HOSTNAME}

restapi:
  listen: '${MY_IP}:8008'
  connect_address: '${MY_IP}:8008'

etcd3:
  hosts:
    - '${NODE1_IP}:2379'
    - '${NODE2_IP}:2379'
    - '${MY_IP}:2379'

bootstrap:
  dcs:
    ttl: 30
    loop_wait: 10
    retry_timeout: 10
    maximum_lag_on_failover: 1048576
    postgresql:
      use_pg_rewind: true
      use_slots: true
      parameters:
        wal_level: replica
        hot_standby: "on"
        max_wal_senders: 10
        max_replication_slots: 10
        wal_keep_size: 256MB
        shared_preload_libraries: 'pgaudit'
        pgaudit.log: 'all'

  initdb:
    - encoding: UTF8
    - data-checksums
    - locale: en_US.UTF-8

  pg_hba:
    - local all postgres trust
    - host replication postgres 127.0.0.1/32 trust
    - host replication replicator ${NODE1_IP}/32 md5
    - host replication replicator ${NODE2_IP}/32 md5
    - host replication replicator ${MY_IP}/32 md5
    - host all all 0.0.0.0/0 md5

  users:
    postgres:
      password: '${SUPER_PASS}'
      options:
        - superuser
    replicator:
      password: '${REPL_PASS}'
      options:
        - replication

postgresql:
  listen: '${MY_IP},127.0.0.1:5432'
  connect_address: '${MY_IP}:5432'
  data_dir: '${PG_DATA_DIR}'
  bin_dir: '/usr/lib/postgresql/${PG_VERSION}/bin'
  pgpass: /tmp/.pgpass

  authentication:
    replication:
      username: replicator
      password: '${REPL_PASS}'
    superuser:
      username: postgres
      password: '${SUPER_PASS}'

  pg_hba:
    - local all postgres trust
    - host replication postgres 127.0.0.1/32 trust
    - host replication replicator ${NODE1_IP}/32 md5
    - host replication replicator ${NODE2_IP}/32 md5
    - host replication replicator ${MY_IP}/32 md5
    - host all all 0.0.0.0/0 md5

  parameters:
    unix_socket_directories: '/var/run/postgresql'

tags:
  nofailover: false
  noloadbalance: false
  clonefrom: false
  nosync: false
EOF

chown postgres:postgres "${PATRONI_CONFIG_DIR}/patroni.yml"
chmod 640 "${PATRONI_CONFIG_DIR}/patroni.yml"

# Servicio Patroni
cat > /etc/systemd/system/patroni.service <<EOF
[Unit]
Description=Patroni — HA PostgreSQL Cluster Agent
After=network.target etcd.service
Wants=etcd.service

[Service]
Type=simple
User=postgres
Group=postgres
ExecStart=${PATRONI_BIN} ${PATRONI_CONFIG_DIR}/patroni.yml
KillMode=process
TimeoutSec=30
Restart=on-failure
RestartSec=5
StandardOutput=append:${PATRONI_LOG_DIR}/patroni.log
StandardError=append:${PATRONI_LOG_DIR}/patroni.log

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
log "Configuracion completada"

# ── PASO 6: Firewall ──────────────────────────────────────────────────────────
step "PASO 6/6 — Firewall (UFW)"
ufw --force reset
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp
ufw allow 5432/tcp
ufw allow 8008/tcp
ufw allow 2379/tcp
ufw allow 2380/tcp
ufw --force enable
log "Firewall configurado"

# Resumen
echo -e "\n${BOLD}${GREEN}╔══════════════════════════════════════════════════════╗${RESET}"
echo -e "${BOLD}${GREEN}║      INSTALACION COMPLETADA — NODO 3                 ║${RESET}"
echo -e "${BOLD}${GREEN}╚══════════════════════════════════════════════════════╝${RESET}"
echo -e "\n${BOLD}Siguientes pasos:${RESET}"
echo -e "  1. En Nodo 1 o Nodo 2, agregar etcd-node3 al cluster:"
echo -e "     ${CYAN}etcdctl member add etcd-node3 --peer-urls=http://${MY_IP}:2380${RESET}"
echo -e "  2. Luego iniciar etcd en este nodo:"
echo -e "     ${CYAN}systemctl start etcd${RESET}"
echo -e "  3. Luego iniciar Patroni:"
echo -e "     ${CYAN}systemctl start patroni${RESET}"
echo -e "  4. Verificar cluster:"
echo -e "     ${CYAN}patronictl -c /etc/patroni/patroni.yml list${RESET}"
echo ""
