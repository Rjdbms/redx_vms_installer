#!/bin/bash

# Get the IP address of the system
IP=$(hostname -I | awk '{print $1}')

# Open the browser with the URL
# google-chrome "http://$IP:8000"
xdg-open "http://$IP:8000"

