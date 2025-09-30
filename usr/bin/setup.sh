#!/bin/bash
# Ensure the script runs with root permissions
if [ "$EUID" -ne 0 ]; then
  echo "Please run as root"
  exit 1
fi
# setting variables
export RELEASE="2.1.0"
export MOUNT="/mnt"
export USERNAME=$(logname)
sudo chown -R $USERNAME:$USERNAME /mnt/
export IP=$(hostname -I | cut -d ' ' -f 1 | xargs)

echo $IP > "/mnt/ip.txt"

export red="\033[1;31m"
export yellow="\033[1;33m"
export green="\033[1;32m"
export reset_color="\033[0m"

if grep -w "0.0.0.0:2375" /lib/systemd/system/docker.service; then 
    echo "Docker port already exposed" 
else 
    echo "Exposing docker port"
    
    line="""ExecStart=\/usr\/bin\/dockerd -H fd:\/\/ --containerd=\/run\/containerd\/containerd.sock"""
    newline="""ExecStart=\/usr\/bin\/dockerd -H fd:\/\/ -H tcp:\/\/0.0.0.0:2375 --containerd=\/run\/containerd\/containerd.sock"""

    sudo sed -i "s/$line/$newline/" /lib/systemd/system/docker.service

    systemctl daemon-reload

    sudo service docker restart

    if curl 'http://0.0.0.0:2375/images/json'; then
      echo "Request was successful"
    else 
      echo "CURL Failed"
    fi
fi

sudo chmod 777 /var/run/docker.sock
# Docker permission
if ! getent group docker > /dev/null; then
  sudo groupadd docker
fi
sudo usermod -aG docker $USERNAME

### perform system update 
echo -e "${yellow} performing system update ${reset_color}"
sudo -S apt update 
# sudo apt install -y curl wget openssh-server net-tools ffmpeg \
#   libhdf5-dev libffi-dev qrencode \
#   ntp ifmetric dialog \
#   zip unzip network-manager traceroute ca-certificates gnupg iperf
sleep 1
echo -e "${green} system update completed ${reset_color}\n"
###

# Api Gateway Setup
echo -e "${yellow} setting up api gateway databases ${reset_color}"
if [ -d "/mnt/kong_data" ]; then 
  echo -e "${green} api gateway database already present ${reset_color}\n"
else
    docker network create kong-net
    docker pull registry.easemyai.com/redx/redx_postgres:9.6.20-alpine
    docker pull registry.easemyai.com/redx/redx_kong:2.2.0-alpine
    sleep 1
    docker run -d \
        --name kong-database \
        --network=kong-net \
        -p 5432:5432 \
        -e "POSTGRES_USER=kong" \
        -e "POSTGRES_DB=kong" \
        -e "POSTGRES_PASSWORD=kong" \
        -v /mnt/kong_data:/var/lib/postgresql/data registry.easemyai.com/redx/redx_postgres:9.6.20-alpine
    sleep 30
    docker run --rm \
        --name bootstrapper \
        --link kong-database:kong-database \
        --network=kong-net \
        -e "KONG_DATABASE=postgres" \
        -e "KONG_PG_HOST=kong-database" \
        -e "KONG_PG_USER=kong" \
        -e "KONG_PG_PASSWORD=kong" registry.easemyai.com/redx/redx_kong:2.2.0-alpine kong migrations bootstrap -v
    sleep 1
    docker rm -f kong-database
    sleep 1
    docker network rm kong-net
    echo -e "${green} api gateway database setup finished ${reset_color}\n"
fi

sudo chown -R ${USER}:${USER} /mnt
mkdir /mnt/static_server
mkdir /mnt/mongo_data
mkdir /mnt/cache

mkdir /mnt/recordingcache
read -p "Enter RAM size for tmpfs (e.g., 1G, 512M): " RAM_SIZE

# Add tmpfs entry in /etc/fstab if not already present
entry="tmpfs   /mnt/recordingcache   tmpfs   defaults,size=$RAM_SIZE   0   0"
if ! grep -q "$entry" /etc/fstab; then
  echo "$entry" | sudo tee -a /etc/fstab > /dev/null
  echo "tmpfs entry added to /etc/fstab."
else
  echo "tmpfs entry already exists in /etc/fstab."
fi

sudo mount -t tmpfs -o size=$RAM_SIZE tmpfs /mnt/recordingcache
echo "tmpfs mounted at /mnt/recordingcache with size $RAM_SIZE"
sudo chmod -R 777 /mnt/recordingcache

# Add cron job to root's crontab if not already present
(sudo crontab -l 2>/dev/null | grep -Fq '/mnt/recordingcache -type f -mmin +5 -delete') || \
(sudo crontab -l 2>/dev/null; echo "*/5 * * * * /usr/bin/find /mnt/recordingcache -type f -mmin +5 -delete") | sudo crontab -

 

arr=("alert_management" "device_management" "file_manager" "host_management" "schedule_management" "service_management" "socket_management" "user_management" "widget_management" "map_management" "recorder/recordings" "recorder/assets" "assets" "playback" "logs_management")

for  ((i=0; i<${#arr[@]}; i++)); do
    mkdir -p "/mnt/static_server/${arr[$i]}"
done
sudo chown -R $USERNAME:$USERNAME /mnt/static_server
echo "script executed from: ${PWD}"
cd /usr/share/redx-installer

sudo chmod -R a+rX /mnt/static_server
sudo chmod +x /usr/share/redx-installer/configs/*
sudo chmod -R a+wr /usr/share/redx-installer/configs/monitoring_configs/grafana_data
sudo cp /usr/share/redx-installer/configs/playback/config.ini /mnt/static_server/playback/
sudo cp /usr/share/icons/logo.png /mnt/static_server/assets

# creating ssl certs for jwt
openssl genpkey -algorithm RSA -out /mnt/private_key.pem -pkeyopt rsa_keygen_bits:2048
openssl rsa -pubout -in /mnt/private_key.pem -out /mnt/public_key.pem

sudo chmod 600 /mnt/private_key.pem
sudo chmod 644 /mnt/public_key.pem

# join docker swarm as manager
docker swarm init --advertise-addr ${IP}


docker compose -f docker-compose.db.yml pull
docker compose -f docker-compose.redis.yml pull 
# docker compose -f docker-compose.etcd.yml pull
docker compose -f docker-compose.kafka.yml pull
docker compose -f docker-compose.prod.yml pull
docker compose -f docker-compose.monitoring.yml pull


docker stack deploy -c docker-compose.db.yml redx
docker stack deploy -c docker-compose.redis.yml redx
docker stack deploy -c docker-compose.kafka.yml redx
# sleep 10
# docker run -d -v ${PWD}/configs/kafka/client.properties:/etc/kafka/client.properties -v ${PWD}/configs/kafka/create_topic.sh:/create_topic.sh --network redx --name kafka-init registry.easemyai.com/redx/redx_cp-kafka:7.2.1 /bin/bash -c /create_topic.sh
# sleep 10
# docker container rm -f kafka-init
docker stack deploy -c docker-compose.kong.yml redx
docker stack deploy -c docker-compose.prod.yml redx
docker stack deploy -c docker-compose.monitoring.yml redx

sleep 120

sudo sh kong_setup.sh

#!/bin/bash
# Ensure the script runs with root permissions
# if [ "$EUID" -ne 0 ]; then
#   echo "Please run as root"
#   exit 1
# fi

# # setting variables
# export RELEASE="2.1.0"
# export MOUNT="/mnt"
# export USERNAME=$(logname)
# sudo chown -R $USERNAME:$USERNAME /mnt/
# export IP=$(hostname -I | cut -d ' ' -f 1 | xargs)

# echo $IP > "/mnt/ip.txt"

# export red="\033[1;31m"
# export yellow="\033[1;33m"
# export green="\033[1;32m"
# export reset_color="\033[0m"

# # Exposing Docker port if not already exposed
# if grep -w "0.0.0.0:2375" /lib/systemd/system/docker.service; then
#     echo "Docker port already exposed"
# else
#     echo "Exposing docker port"

#     line="""ExecStart=\/usr\/bin\/dockerd -H fd:\/\/ --containerd=\/run\/containerd\/containerd.sock"""
#     newline="""ExecStart=\/usr\/bin\/dockerd -H fd:\/\/ -H tcp:\/\/0.0.0.0:2375 --containerd=\/run\/containerd\/containerd.sock"""

#     sudo sed -i "s/$line/$newline/" /lib/systemd/system/docker.service

#     systemctl daemon-reload

#     sudo service docker restart

#     if curl 'http://0.0.0.0:2375/images/json'; then
#       echo "Request was successful"
#     else
#       echo "CURL Failed"
#     fi
# fi

# sudo chmod 777 /var/run/docker.sock

# # Docker permission
# if ! getent group docker > /dev/null; then
#   sudo groupadd docker
# fi
# sudo usermod -aG docker $USERNAME

# ### perform system update
# echo -e "${yellow} performing system update ${reset_color}"
# sudo -S apt update
# # sudo apt install -y curl wget openssh-server net-tools ffmpeg \
# #   libhdf5-dev libffi-dev qrencode \
# #   ntp ifmetric dialog \
# #   zip unzip network-manager traceroute ca-certificates gnupg iperf
# sleep 1
# echo -e "${green} system update completed ${reset_color}\n"

# ### Install Docker CE and Docker Compose Plugin

# echo -e "${yellow} Installing Docker CE and Docker Compose Plugin ${reset_color}"

# # Add Docker's official GPG key:
# sudo apt-get install -y ca-certificates curl
# sudo install -m 0755 -d /etc/apt/keyrings
# sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
# sudo chmod a+r /etc/apt/keyrings/docker.asc

# # Add the Docker repository to Apt sources
# echo \
#   "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu \
#   $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}") stable" | \
#   sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# # Update package index and install Docker
# sudo apt-get update
# sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# # Ensure Docker is installed properly
# docker --version
# docker-compose --version

# # Add user to the Docker group
# sudo groupadd docker
# sudo usermod -aG docker $USER
# newgrp docker

# echo -e "${green} Docker CE and Docker Compose Plugin installed successfully! ${reset_color}"

# ### Api Gateway Setup
# echo -e "${yellow} setting up api gateway databases ${reset_color}"
# if [ -d "/mnt/kong_data" ]; then
#   echo -e "${green} api gateway database already present ${reset_color}\n"
# else
#     docker network create kong-net
#     docker pull registry.easemyai.com/redx/redx_postgres:9.6.20-alpine
#     docker pull registry.easemyai.com/redx/redx_kong:2.2.0-alpine
#     sleep 1
#     docker run -d \
#         --name kong-database \
#         --network=kong-net \
#         -p 5432:5432 \
#         -e "POSTGRES_USER=kong" \
#         -e "POSTGRES_DB=kong" \
#         -e "POSTGRES_PASSWORD=kong" \
#         -v /mnt/kong_data:/var/lib/postgresql/data registry.easemyai.com/redx/redx_postgres:9.6.20-alpine
#     sleep 30
#     docker run --rm \
#         --name bootstrapper \
#         --link kong-database:kong-database \
#         --network=kong-net \
#         -e "KONG_DATABASE=postgres" \
#         -e "KONG_PG_HOST=kong-database" \
#         -e "KONG_PG_USER=kong" \
#         -e "KONG_PG_PASSWORD=kong" registry.easemyai.com/redx/redx_kong:2.2.0-alpine kong migrations bootstrap -v
#     sleep 1
#     docker rm -f kong-database
#     sleep 1
#     docker network rm kong-net
#     echo -e "${green} api gateway database setup finished ${reset_color}\n"
# fi

# # Prepare directories
# sudo chown -R ${USER}:${USER} /mnt
# mkdir /mnt/static_server
# mkdir /mnt/mongo_data
# mkdir /mnt/cache

# mkdir /mnt/recordingcache
# read -p "Enter RAM size for tmpfs (e.g., 1G, 512M): " RAM_SIZE

# # Add tmpfs entry in /etc/fstab if not already present
# entry="tmpfs   /mnt/recordingcache   tmpfs   defaults,size=$RAM_SIZE   0   0"
# if ! grep -q "$entry" /etc/fstab; then
#   echo "$entry" | sudo tee -a /etc/fstab > /dev/null
#   echo "tmpfs entry added to /etc/fstab."
# else
#   echo "tmpfs entry already exists in /etc/fstab."
# fi

# sudo mount -t tmpfs -o size=$RAM_SIZE tmpfs /mnt/recordingcache
# echo "tmpfs mounted at /mnt/recordingcache with size $RAM_SIZE"
# sudo chmod -R 777 /mnt/recordingcache

# # Add cron job to root's crontab if not already present
# (sudo crontab -l 2>/dev/null | grep -Fq '/mnt/recordingcache -type f -mmin +5 -delete') || \
# (sudo crontab -l 2>/dev/null; echo "*/5 * * * * /usr/bin/find /mnt/recordingcache -type f -mmin +5 -delete") | sudo crontab -


# arr=("alert_management" "device_management" "file_manager" "host_management" "schedule_management" "service_management" "socket_management" "user_management" "widget_management" "map_management" "recorder/recordings" "recorder/assets" "assets" "playback" "logs_management")

# for  ((i=0; i<${#arr[@]}; i++)); do
#     mkdir -p "/mnt/static_server/${arr[$i]}"
# done
# sudo chown -R $USERNAME:$USERNAME /mnt/static_server
# echo "script executed from: ${PWD}"
# cd /usr/share/redx-installer

# sudo chmod -R a+rX /mnt/static_server
# sudo chmod +x /usr/share/redx-installer/configs/*
# sudo chmod -R a+wr /usr/share/redx-installer/configs/monitoring_configs/grafana_data
# sudo cp /usr/share/redx-installer/configs/playback/config.ini /mnt/static_server/playback/
# sudo cp /usr/share/icons/logo.png /mnt/static_server/assets

# # creating ssl certs for jwt
# openssl genpkey -algorithm RSA -out /mnt/private_key.pem -pkeyopt rsa_keygen_bits:2048
# openssl rsa -pubout -in /mnt/private_key.pem -out /mnt/public_key.pem

# sudo chmod 600 /mnt/private_key.pem
# sudo chmod 644 /mnt/public_key.pem

# # join docker swarm as manager
# docker swarm init --advertise-addr ${IP}

# # Pulling necessary Docker Compose files
# docker compose -f docker-compose.db.yml pull
# docker compose -f docker-compose.redis.yml pull
# # docker compose -f docker-compose.etcd.yml pull
# docker compose -f docker-compose.kafka.yml pull
# docker compose -f docker-compose.prod.yml pull
# docker compose -f docker-compose.monitoring.yml pull

# # Deploying stacks
# docker stack deploy -c docker-compose.db.yml redx
# docker stack deploy -c docker-compose.redis.yml redx
# docker stack deploy -c docker-compose.kafka.yml redx
# # sleep 10
# # docker run -d -v ${PWD}/configs/kafka/client.properties:/etc/kafka/client.properties -v ${PWD}/configs/kafka/create_topic.sh:/create_topic.sh --network redx --name kafka-init registry.easemyai.com/redx/redx_cp-kafka:7.2.1 /bin/bash -c /create_topic.sh
# # sleep 10
# # docker container rm -f kafka-init
# docker stack deploy -c docker-compose.kong.yml redx
# docker stack deploy -c docker-compose.prod.yml redx
# docker stack deploy -c docker-compose.monitoring.yml redx

# sleep 120

# sudo sh kong_setup.sh
