#!/bin/bash

remove_data(){

for f in $1 ; do
  echo $f
  rm -r $f
done;
}
echo "deleting kafka mounts"


if ! remove_data "/var/lib/kafka/data/*"; then
    echo "no data found to be removed"
fi