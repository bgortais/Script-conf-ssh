#!/bin/bash

if [[ "$EUID" != "0" ]]
then
    echo "Ce script doit être exécuté en tant qu'administrateur !"
    exit 1
fi

echo "Vous entrez dans la configuraton automatique des paramètres de ssh."
read -p "Êtes vous sûr de vouloir modifier les paramètres ssh ? (y/N) " REPONSE_CONF

while [ ! -z $REPONSE_CONF ] && { [ $REPONSE_CONF != y ] && [ $REPONSE_CONF != Y ] && [ $REPONSE_CONF != n ] && [ $REPONSE_CONF != N ]; } do
    read -p "Êtes vous sûr de vouloir modifier les paramètres ssh ? (y/N) " REPONSE_CONF
done

if [ ! -z $REPONSE_CONF ] && { [ $REPONSE_CONF == y ] || [ $REPONSE_CONF == Y ]; } then
    echo "Le programme ce lance."
else
    echo "Arrêt du programme"
    exit
fi

# Vérification de la présence du fichier sshd_config

test -f /etc/ssh/sshd_config

if [ $? -eq 0 ];
then
    echo "Le fichier sshd_config est bien présent."
else
    echo "Vous n'avez pas de fichier sshd_config sur votre machine ! Vérifier dans le répertoire /etc/ssh/"
    exit 1
fi

# Vérification de la présence de sed

dpkg -s sed &> /dev/null

if [ $? -eq 0 ]; then
    echo "Le packet sed est installé !"
else
    echo "Le packet sed n'est pas installé !"
    echo "Installation du packet sed"

    sudo apt update
    apt install sed -y
fi

# Backup du fichier de configuration sshd

test -f /etc/ssh/sshd_config.bak

if [ $? -eq 0 ]
then
    echo "Fichier backup présent"
else
    cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak
fi

echo ""

apt update
apt upgrade -y

echo ""

PORT_NUMBER=$(awk '/^Port/ {print $0}' /etc/ssh/sshd_config | grep -Eo "[0-9]+")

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
    echo "Le port n'a pas changé et est égal à $PORT_NUMBER"
fi

echo ""

IP_SSH_CONFIG=$(awk '/^ListenAddress/ {print $0}' /etc/ssh/sshd_config | grep -Eo "[0-9]*\.[0-9]*\.[0-9]*\.[0-9]*")
IP_ADDRESS_MACHINE=$(ip route get 1.1.1.1 | awk '{for(i=1;i<=NF;i++) if($i=="src") print $(i+1)}')

if [ -z $IP_SSH_CONFIG ] || [[ $IP_SSH_CONFIG != $IP_ADDRESS_MACHINE ]]; then
    echo "Changement de l'adresse IP vers : $IP_ADDRESS_MACHINE"
    sed -i "s/^#\?ListenAddress [0-9]*\.[0-9]*\.[0-9]*\.[0-9]*$/ListenAddress $IP_ADDRESS_MACHINE/" /etc/ssh/sshd_config
else
    echo "L'adresse IP utilisé reste la même : $IP_ADDRESS_MACHINE"
fi

echo ""

# Protocol

Protocol=$(awk '/^#?Protocol/ {print $0}' /etc/ssh/sshd_config | grep -Eo "[0-9]*")

if [ $Protocol ] || [[ $Protocol -ne "2" ]]; then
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

CONNEXION_TIME=$(awk '/^LoginGraceTime/ {print $0}' /etc/ssh/sshd_config | grep -Eo "[0-9]*")

if [[ $CONNEXION_TIME -ne "30" ]]; then
    sed -i "s/^#\?LoginGraceTime.*/LoginGraceTime 30/" /etc/ssh/sshd_config
    echo "Temps de connexion fixé à 30 secondes !"
else
    echo "Temps de connexion déjà configuré à 30 secondes !"
fi

echo ""

#PermitRootLogin

ROOT_ACCESS=$(awk '/^#?PermitRootLogin/ {print $0}' /etc/ssh/sshd_config | grep -Eo "[a-z]*-[a-z]*")

if [[ $ROOT_ACCESS != "no" ]]; then
    sed -i "s/^#\?PermitRootLogin.*/PermitRootLogin no/g" /etc/ssh/sshd_config
    echo "L'accès au compte root par SSH est maintenant interdit !"
else
    echo "L'accès au compte root par SSH est déjà interdit !"
fi

echo ""

#StrictModes

STRICT_MODES=$(awk '/^StrictModes/ {print $0}' /etc/ssh/sshd_config | grep -Eo " [a-z]*")

if [[ $STRICT_MODES != " yes" ]]
then
    sed -i "s/^#\?StrictModes .*/StrictModes yes/g" /etc/ssh/sshd_config
    echo "Le mode SSH strict à été activé !"
else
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

#PermitEmptyPasswords

echo "ATTENTION : autoriser l'accès par mot de passe vide représente un risque de sécurité majeur si le site est acessible depuis internet ! "
#if [ -z $PermitEmptyPasswords ] || [ $PermitEmptyPasswords == y ] || [ $PermitEmptyPasswords == Y ]
#then
#    sed -i "s/#PasswordAuthentication .*/PasswordAuthentication yes/" /etc/ssh/sshd_config
#    sed -i "s/PasswordAuthentication .*/PasswordAuthentication yes/" /etc/ssh/sshd_config
#    echo "Le choix d'authentification par mot de passe vide à été à été déactivé."
#else
#    sed -i "s/#PasswordAuthentication .*/PasswordAuthentication yes/" /etc/ssh/sshd_config
#    sed -i "s/PasswordAuthentication .*/PasswordAuthentication yes/" /etc/ssh/sshd_config
#    echo "L'authentification par mot de passe vide à été à été activé."
#fi

#echo ""

#AllowAgentForwarding
#
#read -p ""
#
#while [ ! -z $ ] && [[ ! $ =~ ^[yYnN]$ ]]
#do
#    read -p "Est-ce que vous souhaitez authoriser l'accès distant pour les utilisateur avec les mots de passe vide "
#done

#echo ""

# Redémarrage des services ssh

systemctl daemon-reload
systemctl restart ssh

#echo ""

systemctl status ssh

echo ""
echo "Les paramètres ont bien été appliqué !"
echo ""

echo "Installation de Fail2ban pour les attaques Brute Force"

dpkg -s fail2ban &> /dev/null

if [[ $? -eq 0 ]]; then
    echo "Fail2ban déjà présent"
else
    apt update
    apt install fail2ban -y
fi

sudo systemctl enable fail2ban
sudo systemctl start fail2ban

# Configuration de fail2ban pour les paramètres sshd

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

sudo cp /etc/apt/apt.conf.d/50unattended-upgrades /etc/apt/apt.conf.d/50unattended-upgrades.bak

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
