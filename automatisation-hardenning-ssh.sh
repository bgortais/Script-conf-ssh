#!/bin/bash

if [[ "$EUID" != "0" ]]
then
    echo "Ce script doit être exécuté en tant qu'administrateur !"
    exit 1
fi

# Vérification de la présence du fichier sshd_config

test -f /etc/ssh/sshd_config

if [ $? -eq 0 ];
then
    echo "Le fichier sshd_config est bien présent."
else
    echo "Vous n'avez pas de fichier sshd_config sur votre machine ! l'installation est en cours !"
    apt purge openssh-server
    apt install openssh-server
fi

# Vérification de la présence de sed

dpkg -s sed &> /dev/null

if [ $? -eq 0 ]; then
    echo "Le packet sed est installé !"
else
    echo "Le packet sed n'est pas installé !"
    echo "Installation du packet sed"

    apt update
    apt install sed -y
fi

# Backup du fichier de configuration sshd

test -f /etc/ssh/sshd_config.bak

if [ $? -eq 0 ]
then
    echo "Le fichier backup du fichier de base ssd_config est présent !"
else
    cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak
    echo ""
fi

test -f /etc/ssh/sshd_config.d/config.conf.bak

echo ""

if [ $? -eq 0 ]
then
    echo "Fichier config.conf présent ! Remplacement à le place de sshd_config"
    cp /etc/ssh/sshd_config.d/config.conf /etc/ssh/sshd_config
else
    echo "Fichier config.conf non présent !"
fi

echo ""

apt update
apt upgrade -y

echo ""

PORT_NUMBER=$(awk '/^#?Port/ {print $0}' /etc/ssh/sshd_config | grep -Eo "[0-9]+")

if [ -z $PORT_NUMBER ] || [ $PORT_NUMBER -lt 1000 ] || [ $PORT_NUMBER -gt 65000 ]
then
    CHANGE_PORT_NUMBER=$(shuf -i 1000-65000 -n 1)
    echo "Changement du port pour le n°$CHANGE_PORT_NUMBER"

    ss -tlnp | grep ":$CHANGE_PORT_NUMBER"
    while [ $? == 0 ]
    do
        CHANGE_PORT_NUMBER=$(shuf -i 1000-65000 -n 1)
        ss -tlnp | grep ":$CHANGE_PORT_NUMBER"
    done

    sed -i "s/^#\?Port [0-9]*/Port $CHANGE_PORT_NUMBER/" /etc/ssh/sshd_config
else
    sed -i "s/^#Port .*/Port $PORT_NUMBER/" /etc/ssh/sshd_config
    echo "Le port n'a pas changé et est égal à $PORT_NUMBER"
fi

echo ""

# IP

IP_SSH_CONFIG=$(awk '/^#?ListenAddress/ {print $0}' /etc/ssh/sshd_config | grep -Eo "[0-9]*\.[0-9]*\.[0-9]*\.[0-9]*")
IP_ADDRESS_MACHINE=$(ip route get 1.1.1.1 | awk '{for(i=1;i<=NF;i++) if($i=="src") print $(i+1)}')

if [ -z $IP_SSH_CONFIG ] || [[ $IP_SSH_CONFIG != $IP_ADDRESS_MACHINE ]]; then
    echo "Changement de l'adresse IP vers : $IP_ADDRESS_MACHINE"
    sed -i "s/^#\?ListenAddress [0-9]*\.[0-9]*\.[0-9]*\.[0-9]*$/ListenAddress $IP_ADDRESS_MACHINE/" /etc/ssh/sshd_config
    sed -i "s/^#\?ListenAddress $/ListenAddress $IP_ADDRESS_MACHINE/" /etc/ssh/sshd_config
else
    sed -i "s/^#ListenAddress [0-9]*\.[0-9]*\.[0-9]*\.[0-9]*$/ListenAddress $IP_ADDRESS_MACHINE/" /etc/ssh/sshd_config
    echo "L'adresse IP utilisé reste la même : $IP_ADDRESS_MACHINE"
fi

echo ""

# Protocol

Protocol=$(awk '/^Protocol/ {print $0}' /etc/ssh/sshd_config | grep -Eo "[0-9]*")

if [[ $Protocol -ne "2" ]]; then
    if ! grep -E 'Protocol[[:space:]]*[0-9]+([.][0-9]+)?' /etc/ssh/sshd_config; then
        sed -i '/^[[:space:]]*#\?ListenAddress[[:space:]].*[0-9a-fA-F:]*:[0-9a-fA-F:]*[[:space:]]*$/a\Protocol 2' /etc/ssh/sshd_config
    else
        sed -i "s/^#\?Protocol .*/Protocol 2/" /etc/ssh/sshd_config
    fi
    echo "Le protocol 2 de SSH est maintenant obligatoire !"
else
    echo "Le protocol 2 de SSH est déjà obligatoire !"
fi

echo ""

#LogLevel

LogLevel=$(awk '/^#?LogLevel/ {print $0}' /etc/ssh/sshd_config | grep -Eo " [a-zA-Z]*")

if [[ $LogLevel != " VERBOSE" ]]; then
    sed -i "s/^#\?LogLevel .*/LogLevel VERBOSE/" /etc/ssh/sshd_config
    echo "Le niveau de log SSH est maintenant sur VERBOSE !"
else
    sed -i "s/^#LogLevel VERBOSE/LogLevel VERBOSE/" /etc/ssh/sshd_config
    echo "Le niveau de log SSH est déjà sur VERBOSE !"
fi

echo ""

# LoginGraceTime

CONNEXION_TIME=$(awk '/^#?LoginGraceTime/ {print $0}' /etc/ssh/sshd_config | grep -Eo "[0-9]*")

if [[ $CONNEXION_TIME -ne "30" ]]; then
    sed -i "s/^#\?LoginGraceTime.*/LoginGraceTime 30/" /etc/ssh/sshd_config
    echo "Temps de connexion fixé à 30 secondes !"
else
    sed -i "s/^#LoginGraceTime 30/LoginGraceTime 30/" /etc/ssh/sshd_config
    echo "Temps de connexion déjà configuré à 30 secondes !"
fi

echo ""

#PermitRootLogin

ROOT_ACCESS=$(awk '/^#?PermitRootLogin/ {print $0}' /etc/ssh/sshd_config | grep -Eo "[a-z]*-[a-z]*")

if [[ $ROOT_ACCESS != "no" ]]; then
    sed -i "s/^#\?PermitRootLogin.*/PermitRootLogin no/g" /etc/ssh/sshd_config
    echo "L'accès au compte root par SSH est maintenant interdit !"
else
    sed -i "s/^#PermitRootLogin no/PermitRootLogin no/g" /etc/ssh/sshd_config
    echo "L'accès au compte root par SSH est déjà interdit !"
fi

echo ""

#StrictModes

STRICT_MODES=$(awk '/^#?StrictModes/ {print $0}' /etc/ssh/sshd_config | grep -Eo " [a-z]*")

if [[ $STRICT_MODES != " yes" ]]
then
    sed -i "s/^#\?StrictModes .*/StrictModes yes/g" /etc/ssh/sshd_config
    echo "Le mode SSH strict à été activé !"
else
    sed -i "s/^#StrictModes yes/StrictModes yes/g" /etc/ssh/sshd_config
    echo "Le mode SSH strict est déjà activé !"
fi

echo ""

#MaxAuthTries

MaxAuthTries=$(awk '/^#?MaxAuthTries/ {print $0}' /etc/ssh/sshd_config | grep -Eo "[0-9]*")

if [ $MaxAuthTries -ne "3" ]
then
    sed -i "s/^#\?MaxAuthTries .*/MaxAuthTries 3/" /etc/ssh/sshd_config
    echo "Le nombre maximum de tentative de connexion est maintenant de 3 !"
else
    sed -i "s/^#MaxAuthTries 3/MaxAuthTries 3/" /etc/ssh/sshd_config
    echo "Le nombre maximum de tentative de connexion est déjà de 3 !"
fi

echo ""

#MaxSessions

MaxSessions=$(awk '/^#?MaxSessions/ {print $0}' /etc/ssh/sshd_config | grep -Eo "[0-9]*")

if [ $MaxSessions -ne "2" ]
then
    sed -i "s/^#\?MaxSessions .*/MaxSessions 2/" /etc/ssh/sshd_config
    echo "Le nombre maximum de sessions est maintenant de 2 !"
else
    sed -i "s/^#MaxSessions 2/MaxSessions 2/" /etc/ssh/sshd_config
    echo "Le nombre maximum de sessions est déjà de 2 !"
fi

echo ""

# PasswordAuthentication

Authmdp=$(test -s /home/*/.ssh/authorized_keys)

if [[ $Authmdp -eq "0" ]]
then
    sed -i "s/^#\?PasswordAuthentication .*/PasswordAuthentication no/" /etc/ssh/sshd_config
    echo "L'authentification par mots de passe à été déactivé."
else
    hostname=$HOSTNAME
    date_file=$(date '+%Y-%m-%d_%H:%M:%S')
    nom_fichier="informations_configuration_$hostname_$date_file.txt"
    touch $nom_fichier


    echo "Nom de la machine : $HOSTNAME" >> $nom_fichier
    echo "Date de modification :" $(date) >> $nom_fichier
    echo "Adresse IP de la machine : $IP_ADDRESS_MACHINE" >> $nom_fichier
    echo "La configuration n'est pas totalement éffectué, il n'y a pas de clé ssh configuré pour se connecter à distance !" >> $nom_fichier
    exit 2
fi

echo ""

#PubkeyAuthentication

PubkeyAuthentication=$(awk '/^#?PubkeyAuthentication/ {print $0}' /etc/ssh/sshd_config | grep -Eo " [a-z]*")

if [[ $PubkeyAuthentication != " yes" ]]
then
    sed -i "s/^#\?PubkeyAuthentication .*/PubkeyAuthentication yes/g" /etc/ssh/sshd_config
    echo "Le mode SSH strict à été activé !"
else
    sed -i "s/^#PubkeyAuthentication yes/PubkeyAuthentication yes/g" /etc/ssh/sshd_config
    echo "Le mode SSH strict est déjà activé !"
fi

echo ""

#PermitEmptyPasswords

PermitEmptyPasswords=$(awk '/^#?PermitEmptyPasswords/ {print $0}' /etc/ssh/sshd_config | grep -Eo " [a-zA-Z]*")

if [[ $PermitEmptyPasswords -ne " no" ]]
then
    sed -i "s/#\?PermitEmptyPasswords .*/PermitEmptyPasswords no/" /etc/ssh/sshd_config
    echo "Le choix d'authentification par mot de passe vide à été à été déactivé."
else
    sed -i "s/#PermitEmptyPasswords no/PermitEmptyPasswords no/" /etc/ssh/sshd_config
    echo "L'authentification par mot de passe vide à été à été activé."
fi

echo ""

#AllowAgentForwarding

AllowAgentForwarding=$(awk '/^#?AllowAgentForwarding/ {print $0}' /etc/ssh/sshd_config | grep -Eo " [a-z]*")

if [[ $AllowAgentForwarding != " no" ]]
then
    sed -i "s/^#\?AllowAgentForwarding .*/AllowAgentForwarding no/" /etc/ssh/sshd_config
    echo "L'option AllowAgentForwarding à été déactivé."
else
    sed -i "s/^#AllowAgentForwarding no/AllowAgentForwarding no/" /etc/ssh/sshd_config
    echo "L'option AllowAgentForwarding est déjà déactivé."
fi

echo ""

#AllowTcpForwarding

AllowTcpForwarding=$(awk '/^#?AllowTcpForwarding/ {print $0}' /etc/ssh/sshd_config | grep -Eo " [a-z]*")

if [ $AllowTcpForwarding != " no" ]
then
    sed -i "s/^#\?AllowTcpForwarding .*/AllowTcpForwarding no/" /etc/ssh/sshd_config
    echo "L'option AllowTcpForwarding à été déactivé."
else
    sed -i "s/^#AllowTcpForwarding no/AllowTcpForwarding no/" /etc/ssh/sshd_config
    echo "L'option AllowTcpForwarding est déjà déactivé."
fi

echo ""

#X11Forwarding

X11Forwarding=$(awk '/^#?X11Forwarding/ {print $0}' /etc/ssh/sshd_config | grep -Eo " [a-z]*")

if [ $X11Forwarding != " no" ]
then
    sed -i "s/^#\?X11Forwarding .*/X11Forwarding no/" /etc/ssh/sshd_config
    echo "L'option X11Forwarding à été déactivé."
else
    sed -i "s/^#X11Forwarding no/X11Forwarding no/" /etc/ssh/sshd_config
    echo "L'option X11Forwarding est déjà déactivé."
fi

echo ""

#TCPKeepAlive

TCPKeepAlive=$(awk '/^#?TCPKeepAlive/ {print $0}' /etc/ssh/sshd_config | grep -Eo " [a-z]*")

if [ $TCPKeepAlive != " no" ]
then
    sed -i "s/^#\?TCPKeepAlive .*/TCPKeepAlive no/" /etc/ssh/sshd_config
    echo "L'option TCPKeepAlive à été déactivé."
else
    sed -i "s/^#TCPKeepAlive no/TCPKeepAlive no/" /etc/ssh/sshd_config
    echo "L'option TCPKeepAlive est déjà déactivé."
fi

echo ""

#ClientAliveInterval

ClientAliveInterval=$(awk '/^#?ClientAliveInterval/ {print $0}' /etc/ssh/sshd_config | grep -Eo "[0-9]*")

if [ $ClientAliveInterval -ne "150" ]
then
    sed -i "s/^#\?ClientAliveInterval .*/ClientAliveInterval 150/" /etc/ssh/sshd_config
    echo "L'intervalle après laquel le serveur SSH envoie un message de maintien est maintenant de 150 secondes !"
else
    sed -i "s/^#ClientAliveInterval 150/ClientAliveInterval 150/" /etc/ssh/sshd_config
    echo "L'intervalle après laquel le serveur SSH envoie un message de maintien est déjà de 150 secondes !"
fi

echo ""

#ClientAliveCountMax

ClientAliveCountMax=$(awk '/^#?ClientAliveCountMax/ {print $0}' /etc/ssh/sshd_config | grep -Eo "[0-9]*")

if [ $ClientAliveCountMax -ne "2" ]
then
    sed -i "s/^#\?ClientAliveCountMax .*/ClientAliveCountMax 2/" /etc/ssh/sshd_config
    echo "Le nombre maximum de messages de maintient de vie de connexion ssh est maintenant de 2 !"
else
    sed -i "s/^#ClientAliveCountMax 2/ClientAliveCountMax 2/" /etc/ssh/sshd_config
    echo "Le nombre maximum de messages de maintient de vie de connexion ssh est déjà de 2 !"
fi

echo ""

#MaxStartups

MaxStartups=$(awk '/^#?MaxStartups/ {print $0}' /etc/ssh/sshd_config | grep -Eo "[0-9]+:[0-9]+:[0-9]+")

if [[ $MaxStartups != "10:30:60" ]]
then
    sed -i "s/^#\?MaxStartups .*/MaxStartups 10:30:60/" /etc/ssh/sshd_config
    echo "La limite de connexions simultanées non authentifiée à été fixé à 10:30:60 !"
else
    sed -i "s/^#MaxStartups 10:30:60/MaxStartups 10:30:60/" /etc/ssh/sshd_config
    echo "La limite de connexions simultanées non authentifiée est déjà à 10:30:60 !"
fi

echo ""

#PermitTunnel

PermitTunnel=$(awk '/^#?PermitTunnel/ {print $0}' /etc/ssh/sshd_config | grep -Eo " [a-z]*")

if [ $PermitTunnel != " no" ]
then
    sed -i "s/^#\?PermitTunnel .*/PermitTunnel no/" /etc/ssh/sshd_config
    echo "L'option PermitTunnel à été déactivé."
else
    sed -i "s/^#PermitTunnel no/PermitTunnel no/" /etc/ssh/sshd_config
    echo "L'option PermitTunnel est déjà déactivé."
fi

# Configuration terminé, copie dans sshd_config.d pour éviter les suppréssions lors des mises à jour

cp /etc/ssh/sshd_config /etc/ssh/sshd_config.d/config.conf

sed -i '/^#/d' /etc/ssh/sshd_config.d/config.conf
sed -i '/^$/d' /etc/ssh/sshd_config.d/config.conf
sed -i '/^Include \/etc\/ssh\/sshd_config\.d\/.*\.conf$/d' /etc/ssh/sshd_config.d/config.conf
sed -i '/^AcceptEnv LANG LC_\* COLORTERM NO_COLOR$/d' /etc/ssh/sshd_config.d/config.conf
sed -i '/^Subsystem[[:space:]]\+sftp[[:space:]]\+\/usr\/lib\/openssh\/sftp-server$/d' /etc/ssh/sshd_config.d/config.conf

cp /etc/ssh/sshd_config.bak /etc/ssh/sshd_config

#echo ""

# Redémarrage des services ssh

systemctl daemon-reload
systemctl restart ssh

echo ""

systemctl status ssh

echo ""
echo "Les paramètres ont bien été appliqué !"
echo ""

echo "Installation de Fail2ban pour les attaques Brute Force !"

dpkg -s fail2ban &> /dev/null

if [[ $? -eq 0 ]]; then
    echo "Fail2ban déjà présent"
else
    apt update
    apt install fail2ban -y
fi

systemctl enable --now fail2ban

# Si fichier conf n'existe pas dans jail.d/ alors créer le fichier sinon le modifier
# dans le fichier : enabled, bantime, maxretry, port, filter, backend, findtime
# Configurer pour que ça bloque avec nftables

test -f /etc/fail2ban/jail.d/sshd.conf

if [ $? == 0 ]
then
    echo "Le fichier jail sshd est déjà présent !"
else
    touch /etc/fail2ban/jail.d/sshd.conf
    echo "le fichier jail sshd à été créé !"
fi

# Configuration de fail2ban pour les paramètres sshd

echo "# Jail SSH" > /etc/fail2ban/jail.d/sshd.conf
echo "[ssh]" >> /etc/fail2ban/jail.d/sshd.conf
echo "enabled = true" >> /etc/fail2ban/jail.d/sshd.conf
echo "bantime = 24h" >> /etc/fail2ban/jail.d/sshd.conf
echo "maxretry = 3" >> /etc/fail2ban/jail.d/sshd.conf
echo "port    = 54821" >> /etc/fail2ban/jail.d/sshd.conf
echo "filter  = sshd" >> /etc/fail2ban/jail.d/sshd.conf
echo "backend = systemd" >> /etc/fail2ban/jail.d/sshd.conf
echo "findtime = 1h" >> /etc/fail2ban/jail.d/sshd.conf
echo "banaction = nftables" >> /etc/fail2ban/jail.d/sshd.conf
echo "banaction_allports = nftables[type=allports]" >> /etc/fail2ban/jail.d/sshd.conf

systemctl restart fail2ban

# Configuration du firewall

dpkg -s nftables &> /dev/null

if [[ $? -eq 0 ]]
then
    echo "Nftables est déjà présent !"
else
    apt update
    apt install nftables -y
fi

# Installation et configuration unattended-upgrades

dpkg -s unattended-upgrades &> /dev/null

if [[ $? -eq 0 ]]
then
    echo "Unattended-upgrades est déjà présent !"
else
    apt update
    apt install unattended-upgrades -y
fi

echo ""

# Backup du fichier 50unattended-upgrades

test -f /etc/apt/apt.conf.d/50unattended-upgrades.bak

if [ $? -eq 0 ];
then
    echo "Le fichier backup 50unattended-upgrades est déjà présent !"
else
    echo "La backup du fichier 50unattended-upgrades à été créé !"
    cp /etc/apt/apt.conf.d/50unattended-upgrades /etc/apt/apt.conf.d/50unattended-upgrades.bak
fi

# Mise des informations dans un fichier

hostname=$HOSTNAME
date_file=$(date '+%Y-%m-%d_%H:%M:%S')
nom_fichier="informations_configuration_$hostname_$date_file.txt"
touch $nom_fichier

# Nom de machine : NOM_MACHINE=$HOSTNAME
echo "Nom de la machine : $HOSTNAME" >> $nom_fichier
echo "Date de modification :" $(date) >> $nom_fichier
echo "Adresse IP de la machine : $IP_ADDRESS_MACHINE" >> $nom_fichier
# echo "$EXTRAIT_PORT"
