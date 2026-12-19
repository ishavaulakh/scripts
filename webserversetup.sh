#!/bin/bash

#Upgrade OS

# Redis configuration
REDIS_MAXMEMORY="256mb"
REDIS_MAXMEMORY_POLICY="allkeys-lru"

# Memcached configuration
MEMCACHED_MEMORY=128
MEMCACHED_CONNECTIONS=1024
MEMCACHED_THREADS=4
MEMCACHED_PORT=11211

upgradeos(){
echo Upgrading operating system before install.
sudo apt update -y && sudo apt upgrade -y
sudo apt install -y zip unzip
sudo timedatectl set-timezone Asia/Kolkata

}

##install postgres

instpostgres(){
sudo apt install -y postgresql postgresql-contrib
}

#Install MySQL

instmysql(){
echo Installing MySql
sudo apt install -y mariadb-server mariadb-client
}

#Install php

instphp(){
echo Installing PHP
sudo apt install -y php php-cli php-fpm php-common php-mysql php-pgsql php-sqlite3 php-zip php-gd     php-imagick     php-mbstring     php-curl     php-xml     php-bcmath     php-intl     php-soap     php-gmp     php-bz2     php-opcache     php-apcu     php-redis     php-memcached     php-memcache     php-igbinary     php-msgpack     php-mongodb     php-ldap     php-snmp     php-tidy     php-enchant     php-pspell     php-dba     php-readline     php-ssh2     php-gnupg     php-amqp     php-mailparse     php-inotify     php-xsl    php-maxminddb     php-uuid     php-gearman     php-interbase     php-rrd     php-smbclient     php-mcrypt     php-redis php-memcached php-memcache php-igbinary php-msgpack     php-fpm     php-mysql     php-curl     php-gd     php-mbstring     php-xml     php-zip     php-intl     php-opcache     php-bcmath     php-imagick
}

#disable apache2

disapache()
{
sudo systemctl disable apache2
sudo systemctl stop apache2
sudo apt remove -y apache2
sudo apt-get purge apache2 apache2-utils apache2.2-bin apache2-common -y

sudo apt-get autoremove -y
}

# install nginx
installnginx()
{
sudo apt install -y nginx
}



# install certbot for let's encrypt
instcertbot()
{
sudo apt install -y certbot python3-certbot-nginx
}

configurephp() {
    echo "[5/8] Configuring PHP..."

    PHP_VERSION=$(php -r 'echo PHP_MAJOR_VERSION.".".PHP_MINOR_VERSION;')

    PHP_CONFIG="/etc/php/${PHP_VERSION}"

    # Common production PHP configuration.
    PHP_SETTINGS=$(cat <<EOF
; Custom production PHP configuration

expose_php = Off
memory_limit = 256M
max_execution_time = 120
max_input_time = 120
max_input_vars = 5000

upload_max_filesize = 128M
post_max_size = 128M
max_file_uploads = 50

date.timezone = ${PHP_TIMEZONE}

display_errors = Off
log_errors = On
error_reporting = E_ALL & ~E_DEPRECATED & ~E_STRICT

file_uploads = On
allow_url_fopen = On

session.use_strict_mode = 1

; OPcache
opcache.enable = 1
opcache.enable_cli = 0
opcache.memory_consumption = 128
opcache.interned_strings_buffer = 16
opcache.max_accelerated_files = 20000
opcache.validate_timestamps = 1
opcache.revalidate_freq = 2
EOF
)

  sudo mkdir -p "$PHP_CONFIG/fpm/conf.d"
   sudo  mkdir -p "$PHP_CONFIG/cli/conf.d"

   sudo  echo "$PHP_SETTINGS" > "$PHP_CONFIG/fpm/conf.d/99-custom.ini"
   sudo  echo "$PHP_SETTINGS" > "$PHP_CONFIG/cli/conf.d/99-custom.ini"

sudo systemctl restart "php${PHP_VERSION}-fpm"
}

# ----------------------------------------------------------
# Install and Configure Redis
# ----------------------------------------------------------

instredis() {
    echo "Installing and optimizing Redis..."

    sudo apt-get install -y redis-server

    # Create custom configuration directory
    sudo mkdir -p /etc/redis/conf.d

    # Include custom configuration
    if ! grep -qF 'include /etc/redis/conf.d/*.conf' /etc/redis/redis.conf; then
        sudo echo 'include /etc/redis/conf.d/*.conf' >> /etc/redis/redis.conf
    fi

    # Custom Redis configuration
    sudo cat > /etc/redis/conf.d/99-custom.conf <<EOF
# Network security
bind 127.0.0.1 ::1
protected-mode yes
port 6379

# Systemd integration
supervised systemd
daemonize no

# Memory optimization
maxmemory ${REDIS_MAXMEMORY}
maxmemory-policy ${REDIS_MAXMEMORY_POLICY}

# Cache-only configuration
appendonly no
save ""

# Performance
tcp-backlog 511
timeout 0
tcp-keepalive 300
databases 4

# Logging
loglevel notice
logfile ""

# Disable dangerous commands
rename-command FLUSHALL ""
rename-command FLUSHDB ""
rename-command CONFIG ""
EOF

   sudo  systemctl enable redis-server
    sudo systemctl restart redis-server

    # Verify Redis
    redis-cli ping

    echo "Redis installed and configured."
}



# ----------------------------------------------------------
# Install and Configure Memcached
# ----------------------------------------------------------

instmemcached() {
    echo "Installing and optimizing Memcached..."

    sudo apt-get install -y memcached

    # Configure Memcached
    sudo cat > /etc/memcached.conf <<EOF
# Memory allocation
-m ${MEMCACHED_MEMORY}

# Network configuration
-p ${MEMCACHED_PORT}
-l 127.0.0.1
-U 0

# User
-u memcache

# Connections
-c ${MEMCACHED_CONNECTIONS}

# Threads
-t ${MEMCACHED_THREADS}

# Maximum item size
-I 2m

# Disable UDP
EOF

   sudo  systemctl enable memcached
   sudo  systemctl enable memcached
    systemctl restart memcached

    echo "Memcached installed and configured."
}


# normalize ww folder
naturalize()
{
sudo adduser $USER www-data
sudo usermod -g www-data $USER
sudo find /var/www/ -type d -exec chmod 755 {} \;
sudo find /var/www/ -type f -exec chmod 644 {} \;
sudo chown -R $USER:www-data /var/www/
}

install()
{
upgradeos
instphp
disapache
installnginx
naturalize
instcertbot
instpostgres
instmysql
configurephp
instredis
instmemcached
}

install
sudo apt autoremove
