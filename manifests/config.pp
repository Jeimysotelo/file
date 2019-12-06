class change_plan_frontend::config inherits change_plan_frontend::params {


#  hourly_CDR_rotate.sh mover los CDRs
cron { 'change_plan_frontend remove oldies':
    command => "/bin/find /var/log/nginx -type f -mtime +3 -name '*.gz' -delete;",
    user    => 'root',
    hour    => '2',
    minute  => '0',
    require => File["${scripts_dir}/hourly_CDR_rotate.sh"],
  }

}