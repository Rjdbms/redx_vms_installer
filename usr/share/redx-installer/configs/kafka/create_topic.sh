#/bin/bash

/usr/bin/kafka-topics --create --topic user_authentication --partitions 1 --bootstrap-server kafka:9092 --if-not-exists --command-config /etc/kafka/client.properties 
echo "topic user_authentication was created"

/usr/bin/kafka-topics --create --topic user_management --partitions 1 --bootstrap-server kafka:9092 --if-not-exists --command-config /etc/kafka/client.properties 
echo "topic user_management was created"

/usr/bin/kafka-topics --create --topic vms --partitions 1 --bootstrap-server kafka:9092 --if-not-exists --command-config /etc/kafka/client.properties 
echo "topic vms was created"

/usr/bin/kafka-topics --create --topic source_management --partitions 1 --bootstrap-server kafka:9092 --if-not-exists --command-config /etc/kafka/client.properties 
echo "topic source_management was created"

/usr/bin/kafka-topics --create --topic socket_management --partitions 1 --bootstrap-server kafka:9092 --if-not-exists --command-config /etc/kafka/client.properties 
echo "topic socket_management was created"

/usr/bin/kafka-topics --create --topic onvif --partitions 1 --bootstrap-server kafka:9092 --if-not-exists --command-config /etc/kafka/client.properties 
echo "topic onvif was created"

/usr/bin/kafka-topics --create --topic recorder --partitions 1 --bootstrap-server kafka:9092 --if-not-exists --command-config /etc/kafka/client.properties 
echo "topic recorder was created"

/usr/bin/kafka-topics --create --topic alert_management --partitions 1 --bootstrap-server kafka:9092 --if-not-exists --command-config /etc/kafka/client.properties 
echo "topic alert_management was created"

/usr/bin/kafka-topics --create --topic file_manager --partitions 1 --bootstrap-server kafka:9092 --if-not-exists --command-config /etc/kafka/client.properties 
echo "topic file_manager was created"