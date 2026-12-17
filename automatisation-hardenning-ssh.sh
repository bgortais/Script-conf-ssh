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

cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak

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

    sed -i "s/^#Port [0-9]*/Port $CHANGE_PORT_NUMBER/" /etc/ssh/sshd_config
    sed -i "s/Port [0-9]*/Port $CHANGE_PORT_NUMBER/" /etc/ssh/sshd_config
else
    echo "Le port n'a pas changé et est égal à $PORT_NUMBER"
fi

echo ""

IP_SSH_CONFIG=$(awk '/^ListenAddress/ {print $0}' /etc/ssh/sshd_config | grep -Eo "[0-9]*\.[0-9]*\.[0-9]*\.[0-9]*")
IP_ADDRESS_MACHINE=$(ip route get 1.1.1.1 | awk '{for(i=1;i<=NF;i++) if($i=="src") print $(i+1)}')

if [ -z $IP_SSH_CONFIG ] || [[ $IP_SSH_CONFIG != $IP_ADDRESS_MACHINE ]]; then
    echo "Changement de l'adresse IP vers : $IP_ADDRESS_MACHINE"
    sed -i "s/^ListenAddress [0-9]*\.[0-9]*\.[0-9]*\.[0-9]*$/ListenAddress $IP_ADDRESS_MACHINE/" /etc/ssh/sshd_config
    sed -i "s/^#ListenAddress [0-9]*\.[0-9]*\.[0-9]*\.[0-9]*$/ListenAddress $IP_ADDRESS_MACHINE/" /etc/ssh/sshd_config
    sed -i "s/^ListenAddress$/ListenAddress $IP_ADDRESS_MACHINE/" /etc/ssh/sshd_config
else
    echo "L'adresse IP utilisé reste la même : $IP_ADDRESS_MACHINE"
fi

echo ""

CONNEXION_TIME=$(awk '/^LoginGraceTime/ {print $0}' /etc/ssh/sshd_config | grep -Eo "[0-9]*")

if [ $CONNEXION_TIME -ne "30" ]; then
    sed -i -E "s/^LoginGraceTime.*/LoginGraceTime 30/" /etc/ssh/sshd_config
    sed -i -E "s/^#LoginGraceTime.*/LoginGraceTime 30/" /etc/ssh/sshd_config
else
    echo "Temps de connexion déjà configuré à 30 secondes !"
fi

echo ""

#PermitRootLogin

ROOT_ACCESS=$(awk '/^PermitRootLogin/ {print $0}' /etc/ssh/sshd_config | grep -Eo "[a-z]*-[a-z]*")

if [ $ROOT_ACCESS != "no" ]; then
    sed -i "s/^#PermitRootLogin.*/PermitRootLogin no/g" /etc/ssh/sshd_config
    echo "L'accès au compte root par SSH est maintenant interdit !"
else
    echo "L'accès au compte root par SSH est déjà interdit !"
fi

echo ""

#StrictModes

STRICT_MODES=$(awk '/^StrictModes/ {print $0}' /etc/ssh/sshd_config | grep -Eo " [a-z]*")

if [ $STRICT_MODES != " yes" ]
then
    sed -i 's/^StrictModes .*/StrictModes yes/g' /etc/ssh/sshd_config
    sed -i 's/^#StrictModes .*/StrictModes yes/g' /etc/ssh/sshd_config
    echo "Le mode SSH strict à été activé !"
else
    echo "Le mode SSH strict est déjà activé !"
fi

#echo ""
#
##MaxAuthTries
#
#read -p "Est-ce que vous voulez modifier le nombre d'essaie de connexion autorisé (par défaut 6) ? (Y/n) " MaxAuthTries
#
#while [ ! -z $MaxAuthTries ] && [[ ! $MaxAuthTries =~ ^[yYnN]$ ]]
#do
#    read -p "Est-ce que vous voulez modifier le nombre d'essaie de connexion autorisé (par défaut 6) ? (Y/n) " MaxAuthTries
#done
#
#if [ -z $MaxAuthTries ] || [ $MaxAuthTries == y ] || [ $MaxAuthTries == Y ]
#then
#    read -p "Combien de tentative de connexion voulez vous autoriser ? " NOMBRE_MAX_CONNEXION
#
#    while [[ ! $NOMBRE_MAX_CONNEXION =~ ^[1-9]$ ]]
#    do
#        read -p "Combien de tentative de connexion voulez vous autoriser ? " NOMBRE_MAX_CONNEXION
#    done
#
#    sed -i "s/MaxAuthTries .*/MaxAuthTries $NOMBRE_MAX_CONNEXION/" /etc/ssh/sshd_config
#    sed -i "s/^#MaxAuthTries .*/MaxAuthTries $NOMBRE_MAX_CONNEXION/" /etc/ssh/sshd_config
#    echo "Le nombre maximum de tentative de connexion à été modifié à" $NOMBRE_MAX_CONNEXION
#else
#    sed -i 's/^#MaxAuthTries .*/MaxAuthTries 6/g' /etc/ssh/sshd_config
#    echo "Votre choix est resté par défaut si vous l'aviez configuré, sinon il est résté à 6 tentatives."
#fi
#
#echo ""
#
##MaxSessions
#
#read -p "Est-ce que vous voulez modifier le nombre maximum de session SSH ? (Y/n) " MaxSessions
#
#while [ ! -z $MaxSessions ] && [[ ! $MaxSessions =~ ^[yYnN]$ ]]
#do
#    read -p "Est-ce que vous voulez modifier le nombre maximum de session SSH ? (Y/n) " MaxSessions
#done
#
#if [ -z $MaxSessions ] || [ $MaxSessions == y ] || [ $MaxSessions == Y ]
#then
#    read -p "Combien de sessions voulez vous autorisez ? " NOMBRE_MAX_SESSIONS
#
#    sed -i "s/MaxSessions .*/MaxSessions $NOMBRE_MAX_SESSIONS/" /etc/ssh/sshd_config
#    sed -i "s/^#MaxSessions .*/MaxSessions $NOMBRE_MAX_SESSIONS/" /etc/ssh/sshd_config
#    echo "Le nombre de session maximim à été configuré à $NOMBRE_MAX_SESSIONS session(s)"
#else
#    sed -i "s/^#MaxSessions .*/MaxSessions 10/" /etc/ssh/sshd_config
#    echo "Le nombre de session possible reste par défaut à 10 ou sur le nombre que vous l'avez configuré parcédement."
#fi
#
#echo ""
#
## PasswordAuthentication
#
#read -p "Est-ce que vous souhaitez modifier les paramètres d'authentification par mot de passe ? (Y/n) " Authmdp
#
#while [ ! -z $Authmdp ] && [[ ! $Authmdp =~ ^[yYnN]$ ]]
#do
#    read -p "Est-ce que vous souhaitez modifier les paramètres d'authentification par mot de passe ? (Y/n) " Authmdp
#done
#
#if [ -z $Authmdp ] || [ $Authmdp == y ] || [ $Authmdp == Y ]
#then
#    echo "ATTENTION : cette option peut vous bloquer votre accès à distance à votre serveur SSH si vous n'avez pas de clé pour y accéder ! Vérifier bien que vous avez une clé pour vous connecter. C'est la seul options une fois la connexion par mots de passe déactivé."
#    read -p "Avez vous une clé SSH qui vous permet de vous connecter à votre machine ? (y/N) " CLE_SSH_VALIDATION
#
#    while [ ! -z $CLE_SSH_VALIDATION ] && [[ ! $CLE_SSH_VALIDATION =~ ^[yYnN]$ ]]
#    do
#         read -p "Avez vous une clé SSH qui vous permet de vous connecter à votre machine ? (y/N) " CLE_SSH_VALIDATION
#    done
#
#    if [ ! -z $CLE_SSH_VALIDATION ] && { [ $CLE_SSH_VALIDATION == y ] || [ $CLE_SSH_VALIDATION == Y ]; }
#    then
#        read -p "Est-ce que vous souhaitez déactiver l'authentification par mots de passe ? (Y/n) " PasswordAuthentication
#
#        while [ ! -z $PasswordAuthentication ] && [[ ! $PasswordAuthentication =~ ^[yYnN]$ ]]
#        do
#             read -p "Est-ce que vous souhaitez déactiver l'authentification par mots de passe ? (Y/n) " PasswordAuthentication
#        done
#
#        if [ -z $PasswordAuthentication ] || [ $PasswordAuthentication == y ] || [ $PasswordAuthentication == Y ]
#        then
#            sed -i "s/#PasswordAuthentication .*/PasswordAuthentication no/" /etc/ssh/sshd_config
#            sed -i "s/PasswordAuthentication .*/PasswordAuthentication no/" /etc/ssh/sshd_config
#            echo "L'authentification par mots de passe à été déactivé."
#        else
#            sed -i "s/#PasswordAuthentication no/PasswordAuthentication no/" /etc/ssh/sshd_config
#            echo "L'authentification par mot de passe est valide si il à été configuré ou laissé comme vous l'avez configuré."
#        fi
#    else
#        echo "Créer une clé SSH."
#        echo ""
#        echo "Manuelle pour créer une clé SSH : "
#        echo "Créer d'abord une clé avec la commande : ssh-keygen"
#        echo "Cette commande à beaucoup d'options nottament pour séléctionner différants algorithmes et bien d'autres. Pour avoir plus d'informations, entrez la commande suivantes : man ssh-keygen"
#        echo "Après avoir créer votre clé, vous pouvez l'envoyé au serveur avec la commande : ssh-copy-id"
#        echo "Si vous voulez plus d'informations sur cette commande, entrez la commande : man ssh-copy-id"
#        exit
#    fi
#else
#    sed -i "s/#PasswordAuthentication yes/PasswordAuthentication yes/" /etc/ssh/sshd_config
#    echo "Le choix d'authentification par mot de passe vide est activé ou laissé comme vous l'avez configuré."
#fi
#
#echo ""
#
##PermitEmptyPasswords
#
#echo "ATTENTION : autoriser l'accès par mot de passe vide représente un risque de sécurité majeur si le site est acessible depuis internet ! "
#read -p "Est-ce que vous souhaitez déactiver l'accès distant pour les utilisateurs avec les mots de passe vide ? (Y/n) " PermitEmptyPasswords
#
#while [ ! -z $PermitEmptyPasswords ] && [[ ! $PermitEmptyPasswords =~ ^[yYnN]$ ]]
#do
#    read -p "Est-ce que vous souhaitez déactiver l'accès distant pour les utilisateurs avec les mots de passe vide ? (Y/n) " PermitEmptyPasswords
#done
#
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
