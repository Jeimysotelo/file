class change_plan_frontend::install {
  include ::daemon::systemd_daemon_reload

  package { 'remove-nginx':
    ensure => 'purged',
    name   => 'nginx',
  }->

  accounts::user { 'nginx':
    ensure     => present,
    managehome => false,
    home       => '/usr/local/openresty',
    system     => true,
    group      => 'nginx',
  }->

  file { '/lib/systemd/system/nginx.service':
    content => template('change_plan_frontend/nginx.systemd.erb'),
    notify  => [
      Class['daemon::systemd_daemon_reload'],
      Service['nginx'],
    ],
  }->

  yumrepo { 'openresty':
    enabled  => 1,
    descr    => 'Official OpenResty Open Source Repository for CentOS',
    baseurl  => 'https://openresty.org/package/centos/$releasever/$basearch',
    gpgcheck => 1,
    gpgkey   => 'https://openresty.org/package/pubkey.gpg',
  }->

  class { 'nginx':
    package_name    => 'openresty',
    package_source  => 'nginx',
    manage_repo     => false,
    add_listen_directive => true,
    worker_connections => 20000,
    worker_rlimit_nofile => 30000,
    log_format      => {
        'change_plan_event_ddr' => '"$time_iso8601","$ddr_evt_uuid","$ddr_evt_msisdn","$ddr_evt_user_agent","$ddr_evt_source","$ddr_evt_event_class","$ddr_evt_event","$ddr_evt_requested_url","$ddr_evt_target","$ddr_evt_target_url","$ddr_evt_response_code","$ddr_evt_action","$request_time"',
    },
    http_raw_append => [
        'init_worker_by_lua_block {',
        '    config = require("config")',
        '    cjson = require("cjson")',
        '    util = require("util")',
        '    crypto = require("crypto")',
        '    modules = require("modules")',
        '}',
        'lua_package_path "?.lua;/usr/local/lib/lua/?.lua;/usr/local/openresty/scripts/?.lua;;";',
        'lua_package_cpath "/usr/lib64/lua/5.1/?.so;;";'
    ],
  }
  package { ['git', 'luarocks', 'gcc', 'lua-devel', 'libgcrypt', 'libgcrypt-devel']:
    ensure   => 'installed',
  }->

  short_routes::luarocks {['luagcrypt']:}
}
