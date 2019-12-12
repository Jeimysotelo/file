class change_plan_frontend::config inherits change_plan_frontend::params {
    

  nginx::resource::server { 'ecarrier.claro.com.co':
    www_root    => '/usr/share/nginx/html/',
    raw_prepend => [
        'set_real_ip_from  130.211.0.0/16;',
        'set_real_ip_from  35.186.229.79;',
        'real_ip_header    X-Forwarded-For;',
        'real_ip_recursive on;',
    ],
    error_pages => {
      403 =>  '/forbidden.html',
    },
    #include_files => ['allowed_ip_ranges.conf'],
    use_default_location => false,
  }

    nginx::resource::location { "cambiatuplan":
    ensure              => present,
    ssl                 => false,
    server              => 'ecarrier.claro.com.co',
    location            => '~* ^/cambiatuplan',
    location_custom_cfg_append => {
      'if' => '($http_x_forwarded_proto = \'http\'){
        rewrite ^ http://ecarrier.claro.com.co/changeplan/api/authentication;
      }'
    }
  } 

  nginx::resource::location { "changeplan":
  ensure              => present,
  ssl                 => false,
  server              => 'ecarrier.claro.com.co',
  location            => '/changeplan',
  location_custom_cfg_append => {
    'alias' => '/usr/share/nginx/html/;',
    # 'if' => '($http_x_forwarded_proto = \'http\'){
    #   rewrite ^ http://35.202.125.120:8031/changeplan/api/authentication;
    # }',
    'try_files' => '$uri $uri/ index.html;',
    }
  }

  # nginx::resource::location { "${domain_name}_changeplan":
  #   ensure         => present,
  #   location       => '/changeplan',
  #   server         => "${domain_name}",
  #   location_custom_cfg_append => {
  #   'add_header' => 'Strict-Transport-Security "max-age=0;";',
  #   },
  #    proxy          => 'http://35.202.125.120:8031/',
  #   }

}