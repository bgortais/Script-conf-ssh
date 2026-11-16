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

# Vérification de la présence de sed

dpkg -s sed &> /dev/null

if [ $? -eq 0 ]; then
    echo "Le packet sed est installé !"
else
    echo "Le packet sed n'est pas installé !"
    read -p "Voulez vous installer le packet sed ? Cela est  essentiel pour continuer la configuration (Y/n) " CHOIX

    while [ ! -z $CHOIX ] && [[ ! $CHOIX =~ ^[yYnN]$ ]]; do
        read -p "Voulez vous installer le packet sed ? (Y/n) " CHOIX
    done

    if [ -z $CHOIX ] || [ $CHOIX == y ] || [ $CHOIX == Y ]
    then
        apt install sed -y
    else
        echo "Programme stoppé : Impossible de configurer ssh automatiquement sans sed."
        exit
    fi
fi

echo ""

read -p "Est-ce que vous souhaitez changer le port par défaut de ssh ? (Y/n) " PORT

while [ ! -z $PORT ] && [[ !  $PORT =~ ^[yYnN]$ ]]; do
    read -p "Est-ce que vous souhaitez changer le port par défaut de ssh ? (Y/n) " PORT
done

if [ -z $PORT ] || [ $PORT == y ] || [ $PORT == Y ]
then
    read -p "Donner le nouveau port que vous voulez : " PORT_NUMBER
    echo "Changement du pour le port " $PORT_NUMBER
    sed -i "s/^#Port [0-9]*/Port $PORT_NUMBER/" /etc/ssh/sshd_config
    sed -i "s/Port [0-9]*/Port $PORT_NUMBER/" /etc/ssh/sshd_config
else
    echo "Le port ssh n'a pas été modifié, il reste par défaut le 22 ou celui qui à été entré par vous."
    sed -i "s/^#Port 22/Port 22/g" /etc/ssh/sshd_config
fi

echo ""

read -p "Voulez-vous modifier l'adresse adresse IPv4 d'accès à votre serveur SSH ? (Y/n) " CHOIX

while [ ! -z $CHOIX ] && [[ ! $CHOIX =~ ^[yYnN]$ ]]
do
    read -p "Voulez-vous modifier l'adresse adresse IPv4 d'accès à votre serveur SSH ? (Y/n) " CHOIX
done

if [ -z $CHOIX ] || [ $CHOIX == y ] || [ $CHOIX == Y ]; then
    read -p "Entrez l'adresse IPv4 que vous voulez configurer pour l'accès au serveur SSH : " IPv4_ADDRESS
    echo "Changement du pour le port" $IPv4_ADDRESS
    sed -i "s/ListenAddress [0-9]*\.[0-9]*\.[0-9]*\.[0-9]*$/ListenAddress $IPv4_ADDRESS/" /etc/ssh/sshd_config
    sed -i "s/^#ListenAddress [0-9]*\.[0-9]*\.[0-9]*\.[0-9]*$/ListenAddress $IPv4_ADDRESS/" /etc/ssh/sshd_config
else
    echo "L'adresse IPv4 n'a pas été changé, le serveur ssh écoute sur toutes vos interfaces réseaux."
    sed -i "s/^#ListenAddress 0\.0\.0\.0$/ListenAddress 0.0.0.0/g" /etc/ssh/sshd_config
fi

echo ""

read -p "Est-ce que vous voulez changer le temps de connection autorisé ? (Y/n) " CONNEXION_TIME

while [ ! -z $PORT ] && [[ ! $PORT =~ ^[yYnN]$ ]]
do
    read -p "Est-ce que vous voulez changer le temps de connection autorisé ? (Y/n) " CONNEXION_TIME
done

if [ -z $CONNEXION_TIME ] || [ $CONNEXION_TIME == y ] || [ $CONNEXION_TIME == Y ]; then
    read -p "Entrez le temps de connexion autorisé pour les utilisateurs en secondes que vous voulez configurer pour l'accès au serveur SSH : " TIME_SECOND
    echo "Changement du pour le port" $TIME_SECOND
    #LoginGraceTime 2m
    sed -i -E "s/LoginGraceTime [0-9]*m?/LoginGraceTime $TIME_SECOND/" /etc/ssh/sshd_config
    sed -i -E "s/^#LoginGraceTime [0-9]*m?/LoginGraceTime $TIME_SECOND/" /etc/ssh/sshd_config
else
    echo "Le temps de connexion authorisé n'a pas été changé, le temps reste à deux minutes si rien n'a été configuré ou sur l'ancien temps configuré."
    sed -i "s/^#ListenAddress 0\.0\.0\.0$/ListenAddress 0.0.0.0/g" /etc/ssh/sshd_config
    sed -i -E "s/^#LoginGraceTime [0-9]*m?/LoginGraceTime 2m/" /etc/ssh/sshd_config
fi

echo ""

#PermitRootLogin prohibit-password

read -p "Est-ce que vous souhaitez modifier les paramètres d'accès root en SSH à distance ? (Y/n) " ROOT_ACCESS

while [ ! -z $ROOT_ACCESS ] && [[ ! $ROOT_ACCESS =~ ^[yYnN]$ ]]; do
    read -p "Est-ce que vous souhaitez modifier les paramètres d'accès root en SSH à distance ? (Y/n) " ROOT_ACCESS
done

if [ -z $ROOT_ACCESS ] || [ $ROOT_ACCESS == y ] || [ $ROOT_ACCESS == Y ]; then
    echo "Tois options s'offre à vous :"
    echo "1 - Plus d'accès root à distance"
    echo "2 - laisser totalement l'accès à distance"
    echo "3 - laisser l'accès root uniquement par clé"
    read -p "Quel options souhaitez vous ? " CHOIX_ROOT_ACCESS

    while [[ ! $CHOIX_ROOT_ACCESS =~ ^[123]$ ]]; do
	echo ""
	echo "Tois options s'offre à vous :"
	echo "1 - Plus d'accès root à distance"
	echo "2 - laisser totalement l'accès à distance"
	echo "3 - laisser l'accès root uniquement par clé"
	read -p "Quel options souhaitez vous ? " CHOIX_ROOT_ACCESS
    done

    if [ $CHOIX_ROOT_ACCESS == '1' ]; then
        sed -i '/"/! s/^#PermitRootLogin .*/PermitRootLogin no/g' /etc/ssh/sshd_config
        sed -i '/"/! s/^PermitRootLogin .*/PermitRootLogin no/g' /etc/ssh/sshd_config
    elif [ $CHOIX_ROOT_ACCESS == '2' ]
    then
        sed -i '/"/! s/^#PermitRootLogin .*/PermitRootLogin yes/g' /etc/ssh/sshd_config
        sed -i '/"/! s/^PermitRootLogin .*/PermitRootLogin yes/g' /etc/ssh/sshd_config
    elif [ $CHOIX_ROOT_ACCESS == '3' ]
    then
        sed -i '/"/! s/^#PermitRootLogin .*/PermitRootLogin prohibit-password/g' /etc/ssh/sshd_config
        sed -i '/"/! s/^PermitRootLogin .*/PermitRootLogin prohibit-password/g' /etc/ssh/sshd_config
    else
        sed -i "s/^#PermitRootLogin prohibit-password/PermitRootLogin prohibit-password/g" /etc/ssh/sshd_config
        echo "L'option de connexion SSH depuis le compte root reste par défaut par la connexion par clée uniquement, ou par la méthode dont vous l'avez configuré précedement."
    fi
else
    sed -i "s/^#PermitRootLogin prohibit-password/PermitRootLogin prohibit-password/g" /etc/ssh/sshd_config
    echo "L'option de connexion SSH depuis le compte root reste par défaut par la connexion par clée uniquement, ou par la méthode dont vous l'avez configuré précedement."
fi

echo ""

read -p "Voulez-vous redémarrer le serveur SSH pour appliquer les paramètres modifiés ? (Y/n) " REDEMARRAGE

while [ ! -z $REDEMARRAGE ] && [[ ! $REDEMARRAGE =~ ^[yYnN]$ ]]; do
    read -p "Voulez-vous redémarrer le serveur SSH pour appliquer les paramètres modifiés ? (Y/n) " REDEMARRAGE
done

if [ -z $REDEMARRAGE ] || [ $REDEMARRAGE == y ] || [ $REDEMARRAGE == Y ]
then
    systemctl daemon-reload
    systemctl restart ssh
    echo ""
    systemctl status ssh
    echo ""
    echo "Les paramètres ont bien été appliqué !"
    exit
else
    echo "Fin du programme, SSH n'a pas été redémarré et les modifications n'ont pas été validé."
    exit
fi
