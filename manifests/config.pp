class change_plan_frontend::config inherits change_plan_frontend::params {

  change_plan_frontend::nginx { 'ecarrier.claro.com.co':
    domain_name => 'ecarrier.claro.com.co',
  }

  ensure_resource('file', ['/opt/fonyou',],{'ensure' => 'directory'})
  ensure_resource('file', ['/opt/fonyou/scripts',],{'ensure' => 'directory'})

  file { "${scripts_dir}/nginx_hourly_CDR_rotate.sh":
    content => template("${module_name}/nginx_hourly_CDR_rotate.sh.erb"),
    owner   => 'root',
    group   => 'root',
    mode    => '0755',
  }

  cron { 'change_plan ddr hourly rotate':
    command => "${scripts_dir}/nginx_hourly_CDR_rotate.sh",
    user    => 'root',
    hour    => '*',
    minute  => '*/10',
    require => File["${scripts_dir}/nginx_hourly_CDR_rotate.sh"],
  }

  cron { 'change_plan ddr remove oldies':
    command => "/bin/find /var/log/nginx -type f -mtime +3 -name '*.gz' -delete;",
    user    => 'root',
    hour    => '2',
    minute  => '0',
    require => File["${scripts_dir}/nginx_hourly_CDR_rotate.sh"],
  }

  cron { 'change_plan log compress oldies':
    command => "/bin/find /var/log/nginx_hourly_CDR_rotate*.log -mtime +1 -exec gzip {} \;",
    user    => 'root',
    hour    => '2',
    minute  => '0',
    require => File["${scripts_dir}/nginx_hourly_CDR_rotate.sh"],
  }

  cron { 'change_plan log remove oldies':
    command => "/bin/find /var/log/nginx_hourly_CDR_rotate*.gz -type f -mtime +3 -name '*.gz' -delete;",
    user    => 'root',
    hour    => '2',
    minute  => '0',
    require => File["${scripts_dir}/nginx_hourly_CDR_rotate.sh"],
  }

}
