#!/bin/sh
count=0
while :
do
count=$((count+1))
echo "Testing Live Migration.. Press Ctrl+C to stop..."
echo "Count =" $count
date
sleep 1
done
