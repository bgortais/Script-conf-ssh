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
    read -p "Voulez vous installer le packet sed ? Cela est essentiel pour continuer la configuration (Y/n) " CHOIX

    while [ ! -z $CHOIX ] && [[ ! $CHOIX =~ ^[yYnN]$ ]]; do
        read -p "Voulez vous installer le packet sed ? (Y/n) " CHOIX
    done

    if [ -z $CHOIX ] || [ $CHOIX == y ] || [ $CHOIX == Y ]
    then
        sudo apt update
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
    echo "Changement du port pour le n°" $PORT_NUMBER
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

# Protocol

read -p "Est-ce que vous souhaitez imposer le protocole 2 de SSH pour les connexions à cette machine ? (Y/n) " Protocol

while [ ! -z $Protocol ] && [[ ! $Protocol =~ ^[yYnN]$ ]]
do
    read -p "Est-ce que vous souhaitez imposer le protocole 2 de SSH pour les connexions à cette machine ? (Y/n) " Protocol
done

if [ -z $Protocol ] || [ $Protocol == y ] || [ $Protocol == Y ]; then
    if ! grep -E 'Protocol[[:space:]]*[0-9]+([.][0-9]+)?' /etc/ssh/sshd_config; then
        sed -i '/^[[:space:]]*#\?ListenAddress[[:space:]].*[0-9a-fA-F]:[0-9a-fA-F:]*[[:space:]]*$/a\Protocol 2' /etc/ssh/sshd_config
    else
        sed -i "s/Protocol .*/Protocol 2/" /etc/ssh/sshd_config
        sed -i "s/^#Protocol .*/Protocol 2/" /etc/ssh/sshd_config
    fi
    echo "Le protocol 2 de SSH est maintenant obligatoire !"
else
    echo "Le protocol 2 de SSH n'est pas obligatoire !"
fi

echo ""

read -p "Est-ce que vous voulez changer le temps de connection autorisé ? (Y/n) " CONNEXION_TIME

while [ ! -z $CONNEXION_TIME ] && [[ ! $CONNEXION_TIME =~ ^[yYnN]$ ]]
do
    read -p "Est-ce que vous voulez changer le temps de connection autorisé ? (Y/n) " CONNEXION_TIME
done

if [ -z $CONNEXION_TIME ] || [ $CONNEXION_TIME == y ] || [ $CONNEXION_TIME == Y ]; then
    read -p "Entrez le temps de connexion autorisé pour les utilisateurs en secondes que vous voulez configurer pour l'accès au serveur SSH : " TIME_SECOND
    echo "Le temps de connexion que vous avez entré est de" $TIME_SECOND "secondes."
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
    echo ""
    echo "Tois options s'offre à vous :"
    echo "1 - Plus d'accès root à distance"
    echo "2 - laisser totalement l'accès root à distance"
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
        echo "La connexion SSH à été déactivé pour l'utilisateur root."
    elif [ $CHOIX_ROOT_ACCESS == '2' ]
    then
        sed -i '/"/! s/^#PermitRootLogin .*/PermitRootLogin yes/g' /etc/ssh/sshd_config
        sed -i '/"/! s/^PermitRootLogin .*/PermitRootLogin yes/g' /etc/ssh/sshd_config
        echo "La connexion SSH à été activé pour l'utilisateur root."
    elif [ $CHOIX_ROOT_ACCESS == '3' ]
    then
        sed -i '/"/! s/^#PermitRootLogin .*/PermitRootLogin prohibit-password/g' /etc/ssh/sshd_config
        sed -i '/"/! s/^PermitRootLogin .*/PermitRootLogin prohibit-password/g' /etc/ssh/sshd_config
        echo "La connexion SSH de l'utilisateur root à été configuré sur : uniquement par clé."
    else
        sed -i "s/^#PermitRootLogin prohibit-password/PermitRootLogin prohibit-password/g" /etc/ssh/sshd_config
        echo "L'option de connexion SSH depuis le compte root reste par défaut par la connexion par clée uniquement, ou par la méthode dont vous l'avez configuré précedement."
    fi
else
    sed -i "s/^#PermitRootLogin prohibit-password/PermitRootLogin prohibit-password/g" /etc/ssh/sshd_config
    echo "L'option de connexion SSH depuis le compte root reste par défaut par la connexion par clée uniquement, ou par la méthode dont vous l'avez configuré précedement."
fi

echo ""

#StrictModes yes

read -p "Est-ce que vous souhaitez activer le modes sctrict de SSH ? (Y/n) " STRICT_MODES

while [ ! -z $STRICT_MODES ] && [[ ! $STRICT_MODES =~ ^[yYnN]$ ]]; do
    read -p "Est-ce que vous souhaitez activer le modes sctrict de SSH ? (Y/n) " STRICT_MODES
done

if [ -z $STRICT_MODES ] || [ $STRICT_MODES == y ] || [ $STRICT_MODES == Y ]
then
    sed -i 's/^#StrictModes .*/StrictModes yes/g' /etc/ssh/sshd_config
    sed -i 's/^StrictModes .*/StrictModes yes/g' /etc/ssh/sshd_config
    echo "Le mode SSH strict à été activé."
else
    sed -i 's/^#StrictModes .*/StrictModes no/g' /etc/ssh/sshd_config
    echo "Votre choix est resté par défaut si vous l'aviez configuré, sinon il à été déactivé."
fi

echo ""

#MaxAuthTries

read -p "Est-ce que vous voulez modifier le nombre d'essaie de connexion autorisé (par défaut 6) ? (Y/n) " MaxAuthTries

while [ ! -z $MaxAuthTries ] && [[ ! $MaxAuthTries =~ ^[yYnN]$ ]]
do
    read -p "Est-ce que vous voulez modifier le nombre d'essaie de connexion autorisé (par défaut 6) ? (Y/n) " MaxAuthTries
done

if [ -z $MaxAuthTries ] || [ $MaxAuthTries == y ] || [ $MaxAuthTries == Y ]
then
    read -p "Combien de tentative de connexion voulez vous autoriser ? " NOMBRE_MAX_CONNEXION

    while [[ ! $NOMBRE_MAX_CONNEXION =~ ^[1-9]$ ]]
    do
        read -p "Combien de tentative de connexion voulez vous autoriser ? " NOMBRE_MAX_CONNEXION
    done

    sed -i "s/MaxAuthTries .*/MaxAuthTries $NOMBRE_MAX_CONNEXION/" /etc/ssh/sshd_config
    sed -i "s/^#MaxAuthTries .*/MaxAuthTries $NOMBRE_MAX_CONNEXION/" /etc/ssh/sshd_config
    echo "Le nombre maximum de tentative de connexion à été modifié à" $NOMBRE_MAX_CONNEXION
else
    sed -i 's/^#MaxAuthTries .*/MaxAuthTries 6/g' /etc/ssh/sshd_config
    echo "Votre choix est resté par défaut si vous l'aviez configuré, sinon il est résté à 6 tentatives."
fi

echo ""

#MaxSessions

read -p "Est-ce que vous voulez modifier le nombre maximum de session SSH ? (Y/n) " MaxSessions

while [ ! -z $MaxSessions ] && [[ ! $MaxSessions =~ ^[yYnN]$ ]]
do
    read -p "Est-ce que vous voulez modifier le nombre maximum de session SSH ? (Y/n) " MaxSessions
done

if [ -z $MaxSessions ] || [ $MaxSessions == y ] || [ $MaxSessions == Y ]
then
    read -p "Combien de sessions voulez vous autorisez ? " NOMBRE_MAX_SESSIONS

    sed -i "s/MaxSessions .*/MaxSessions $NOMBRE_MAX_SESSIONS/" /etc/ssh/sshd_config
    sed -i "s/^#MaxSessions .*/MaxSessions $NOMBRE_MAX_SESSIONS/" /etc/ssh/sshd_config
    echo "Le nombre de session maximim à été configuré à $NOMBRE_MAX_SESSIONS session(s)"
else
    sed -i "s/^#MaxSessions .*/MaxSessions 10/" /etc/ssh/sshd_config
    echo "Le nombre de session possible reste par défaut à 10 ou sur le nombre que vous l'avez configuré parcédement."
fi

echo ""

# PasswordAuthentication

read -p "Est-ce que vous souhaitez modifier les paramètres d'authentification par mot de passe ? (Y/n) " Authmdp

while [ ! -z $Authmdp ] && [[ ! $Authmdp =~ ^[yYnN]$ ]]
do
    read -p "Est-ce que vous souhaitez modifier les paramètres d'authentification par mot de passe ? (Y/n) " Authmdp
done

if [ -z $Authmdp ] || [ $Authmdp == y ] || [ $Authmdp == Y ]
then
    echo "ATTENTION : cette option peut vous bloquer votre accès à distance à votre serveur SSH si vous n'avez pas de clé pour y accéder ! Vérifier bien que vous avez une clé pour vous connecter. C'est la seul options une fois la connexion par mots de passe déactivé."
    read -p "Avez vous une clé SSH qui vous permet de vous connecter à votre machine ? (y/N) " CLE_SSH_VALIDATION

    while [ ! -z $CLE_SSH_VALIDATION ] && [[ ! $CLE_SSH_VALIDATION =~ ^[yYnN]$ ]]
    do
         read -p "Avez vous une clé SSH qui vous permet de vous connecter à votre machine ? (y/N) " CLE_SSH_VALIDATION
    done

    if [ ! -z $CLE_SSH_VALIDATION ] && { [ $CLE_SSH_VALIDATION == y ] || [ $CLE_SSH_VALIDATION == Y ]; }
    then
        read -p "Est-ce que vous souhaitez déactiver l'authentification par mots de passe ? (Y/n) " PasswordAuthentication

        while [ ! -z $PasswordAuthentication ] && [[ ! $PasswordAuthentication =~ ^[yYnN]$ ]]
        do
             read -p "Est-ce que vous souhaitez déactiver l'authentification par mots de passe ? (Y/n) " PasswordAuthentication
        done

        if [ -z $PasswordAuthentication ] || [ $PasswordAuthentication == y ] || [ $PasswordAuthentication == Y ]
        then
            sed -i "s/#PasswordAuthentication .*/PasswordAuthentication no/" /etc/ssh/sshd_config
            sed -i "s/PasswordAuthentication .*/PasswordAuthentication no/" /etc/ssh/sshd_config
            echo "L'authentification par mots de passe à été déactivé."
        else
            sed -i "s/#PasswordAuthentication no/PasswordAuthentication no/" /etc/ssh/sshd_config
            echo "L'authentification par mot de passe est valide si il à été configuré ou laissé comme vous l'avez configuré."
        fi
    else
        echo "Créer une clé SSH."
        echo ""
        echo "Manuelle pour créer une clé SSH : "
        echo "Créer d'abord une clé avec la commande : ssh-keygen"
        echo "Cette commande à beaucoup d'options nottament pour séléctionner différants algorithmes et bien d'autres. Pour avoir plus d'informations, entrez la commande suivantes : man ssh-keygen"
        echo "Après avoir créer votre clé, vous pouvez l'envoyé au serveur avec la commande : ssh-copy-id"
        echo "Si vous voulez plus d'informations sur cette commande, entrez la commande : man ssh-copy-id"
        exit
    fi
else
    sed -i "s/#PasswordAuthentication yes/PasswordAuthentication yes/" /etc/ssh/sshd_config
    echo "Le choix d'authentification par mot de passe vide est activé ou laissé comme vous l'avez configuré."
fi

echo ""

#PermitEmptyPasswords

echo "ATTENTION : autoriser l'accès par mot de passe vide représente un risque de sécurité majeur si le site est acessible depuis internet ! "
read -p "Est-ce que vous souhaitez déactiver l'accès distant pour les utilisateurs avec les mots de passe vide ? (Y/n) " PermitEmptyPasswords

while [ ! -z $PermitEmptyPasswords ] && [[ ! $PermitEmptyPasswords =~ ^[yYnN]$ ]]
do
    read -p "Est-ce que vous souhaitez déactiver l'accès distant pour les utilisateurs avec les mots de passe vide ? (Y/n) " PermitEmptyPasswords
done

if [ -z $PermitEmptyPasswords ] || [ $PermitEmptyPasswords == y ] || [ $PermitEmptyPasswords == Y ]
then
    sed -i "s/#PasswordAuthentication .*/PasswordAuthentication yes/" /etc/ssh/sshd_config
    sed -i "s/PasswordAuthentication .*/PasswordAuthentication yes/" /etc/ssh/sshd_config
    echo "Le choix d'authentification par mot de passe vide à été à été déactivé."
else
    sed -i "s/#PasswordAuthentication .*/PasswordAuthentication yes/" /etc/ssh/sshd_config
    sed -i "s/PasswordAuthentication .*/PasswordAuthentication yes/" /etc/ssh/sshd_config
    echo "L'authentification par mot de passe vide à été à été activé."
fi

echo ""

#AllowAgentForwarding

echo "Déactiver l'option allowAgentForwarding est recommendé. Cela évite l'exposition des clés SSH à des risques de piratage d'agent sur des hôtes intermédiaire."
read -p "Est-ce que vous souhaitez déactiver l'option allowAgentForwarding ? (Y/n) " AllowAgentForwarding

while [ -z $AllowAgentForwarding ] && [[ ! $AllowAgentForwarding =~ ^[yYnN]$ ]]
do
    read -p "Est-ce que vous souhaitez déactiver l'option allowAgentForwarding ? (Y/n) " AllowAgentForwarding
done

if [ -z $AllowAgentForwarding ] || [ $AllowAgentForwarding == y] || [ $AllowAgentForwarding == Y ]
then
    sed -i "s/^#AllowAgentForwarding .*/AllowAgentForwarding no/" /etc/ssh/sshd_config
    sed -i "s/^AllowAgentForwarding .*/AllowAgentForwarding no/" /etc/ssh/sshd_config
    echo "L'option AllowAgentForwarding à été déactivé."
else
    sed -i "s/^#AllowAgentForwarding yes/AllowAgentForwarding yes/" /etc/ssh/sshd_config
    echo "L'option AllowAgentForwarding reste activé ou sur les paramètres que vous lui avez attribué."
fi

echo ""

# AllowTcpForwarding

read -p "Est-ce que vous souhaitez déactiver l'option AllowTcpForwarding (contrôle la capacité des clients à établir des tunnels TCP à travers le serveur) ? (Y/n) " AllowTcpForwarding

while [ -z $AllowTcpForwarding ] && [[ ! $AllowTcpForwarding =~ ^[yYnN]$ ]]
do
    read -p "Est-ce que vous souhaitez déactiver l'option AllowTcpForwarding (contrôle la capacité des clients à établir des tunnels TCP à travers le serveur) ? (Y/n) " AllowTcpForwarding
done

if [ -z $AllowTcpForwarding ] || [ $AllowTcpForwarding == y] || [ $AllowTcpForwarding == Y ]
then
    sed -i "s/^#AllowTcpForwarding .*/AllowTcpForwarding no/" /etc/ssh/sshd_config
    sed -i "s/^AllowTcpForwarding .*/AllowTcpForwarding no/" /etc/ssh/sshd_config
    echo "L'option AllowTcpForwarding à été déactivé."
else
    sed -i "s/^#AllowTcpForwarding yes/AllowTcpForwarding yes/" /etc/ssh/sshd_config
    echo "L'option AllowTcpForwarding reste activé ou sur les paramètres que vous lui avez attribué."
fi

echo ""

# X11Forwarding

read -p "Est-ce que vous souhaitez déactiver l'option X11Forwarding, ça évite l'accès par interface graphique au applications à distance (Y/n) " X11Forwarding

while [ -z $X11Forwarding ] && [[ ! $X11Forwarding =~ ^[yYnN]$ ]]
do
    read -p "Est-ce que vous souhaitez déactiver l'option X11Forwarding, ça évite l'accès par interface graphique au applications à distance (Y/n) " X11Forwarding
done

if [ -z $X11Forwarding ] || [ $X11Forwarding == y] || [ $X11Forwarding == Y ]
then
    sed -i "s/^#X11Forwarding .*/X11Forwarding no/" /etc/ssh/sshd_config
    sed -i "s/^X11Forwarding .*/X11Forwarding no/" /etc/ssh/sshd_config
    echo "L'option X11Forwarding à été déactivé."
else
    sed -i "s/^#X11Forwarding yes/X11Forwarding yes/" /etc/ssh/sshd_config
    echo "L'option X11Forwarding reste activé ou sur les paramètres que vous lui avez attribué."
fi

echo ""

# TCPKeepAlive

read -p "" TCPKeepAlive

while [ -z $X11Forwarding ] && [[ ! $X11Forwarding =~ ^[yYnN]$ ]]
do
    read -p "" TCPKeepAlive
done

if [ -z $X11Forwarding ] || [ $X11Forwarding == y] || [ $X11Forwarding == Y ]
then
    sed -i "s/^#X11Forwarding .*/X11Forwarding no/" /etc/ssh/sshd_config
    sed -i "s/^X11Forwarding .*/X11Forwarding no/" /etc/ssh/sshd_config
    echo "L'option X11Forwarding à été déactivé."
else
    sed -i "s/^#X11Forwarding yes/X11Forwarding yes/" /etc/ssh/sshd_config
    echo "L'option X11Forwarding reste activé ou sur les paramètres que vous lui avez attribué."
fi

echo ""

# Redémarrage du service ssh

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
