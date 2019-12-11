class change_plan_frontend::config inherits change_plan_frontend::params {
    
    nginx::resource::location { "cambiatuplan":
    ensure              => present,
    ssl                 => false,
    server              => 'ecarrier.claro.com.co',
    location            => '~* ^/cambiatuplan',
    location_custom_cfg_append => {
      'if' => '($http_x_forwarded_proto = \'http\'){
        rewrite ^ http://ecarrier.claro.com.co/cambioplan/;
      }'
    }
  } 

  nginx::resource::location { "cambioplan":
  ensure              => present,
  ssl                 => false,
  server              => 'ecarrier.claro.com.co',
  location            => '/cambioplan',
  location_custom_cfg_append => {
    'alias' => '/usr/share/nginx/html/;',
    'if' => '($http_x_forwarded_proto = \'http\'){
      rewrite ^ http://ecarrier.claro.com.co/changeplan/api/authentication;
    }',
    'try_files' => '$uri $uri/ index.html;',
    }
  }

  nginx::resource::location { "${domain_name}_changeplan":
    ensure         => present,
    location       => '/changeplan',
    server         => "${domain_name}",
    location_custom_cfg_append => {
    'add_header' => 'Strict-Transport-Security "max-age=0;";',
    },
     proxy          => 'http://10.60.130.87:8031/',
    }

}