#!/bin/bash

if [ "$#" -eq  "0" ]
    then
        YEAR=$(date -d '1 hour ago' +%Y)
        MONTH=$(date -d '1 hour ago' +%m)
        DAY=$(date -d '1 hour ago' +%d)
        HOURNOW=$(date +%H -d '1 hour ago')
    else
        YEAR=$(date -d "$1" +%Y)
        MONTH=$(date -d "$1" +%m)
        DAY=$(date -d "$1" +%d)
        HOURNOW=$(date -d "$1" +%H)
        
fi

cloud_project='vega-1316'
dataset_prefix="vega_odatos_eu_"

CDRS_PORTAL="browser browser_bl app blacklist"
FLOW_VERSION="v3.5"

FLOW_BQ_SECURE=$(echo $FLOW_VERSION|sed 's/\./_/g')

schema='recordDate:TIMESTAMP,msisdn:STRING,profile:STRING,roaming:STRING,returnURL:STRING,returnHost:STRING,headers:STRING,sessionId:STRING,userAgent:STRING,realIp:STRING,referer:STRING,requestURL:STRING,type:STRING,target:STRING,action:STRING'

clustered=msisdn,profile,userAgent,realIp

echo "[$(date)] Importing to BigQuery gs://vega_odatos_eu/cdr/front_end/app/*/*${YEAR}/${MONTH}/${DAY}/*${HOUR}*)"

for cdr in $CDRS_PORTAL; do

  TABLE_NAME="${dataset_prefix}${YEAR}.profile_${cdr}_${FLOW_BQ_SECURE}_${YEAR}_${MONTH}"

  echo "[$(date)] Creating table ${TABLE_NAME} in Bigquery"

  #bq mk --time_partitioning_type=DAY --clustering_fields $clustered ${cloud_project}:${TABLE_NAME} $schema
  bq mk --time_partitioning_type=DAY "${cloud_project}:${TABLE_NAME}" "$schema"

  gstorage_uri_list=$(for file in $(for file_a in $(gsutil ls -d gs://vega_odatos_eu/cdr/front_end/app/odatos-*/${YEAR}/${MONTH}/${DAY}/odatos.telcel.com.access.${cdr}_${FLOW_VERSION}.cdr-${YEAR}${MONTH}${DAY}* ); do basename $file_a;done |sort -h|uniq);do echo -n "gs://vega_odatos_eu/cdr/front_end/app/odatos-balancer-pro-*/${YEAR}/${MONTH}/${DAY}/$file,";done|sed 's/,$//g')

  bq load --replace --allow_jagged_rows --ignore_unknown_values --max_bad_records=1000 --source_format=CSV "${cloud_project}:${TABLE_NAME}\$${YEAR}${MONTH}${DAY}" "${gstorage_uri_list}"
done
