define change_plan_frontend::nginx(
    String $domain_name = 'ecarrier.claro.com.co',
) {
    include change_plan_frontend::params
    $changeplan_base_uri1 = lookup('changeplan.base_uri1')
    $changeplan_base_uri2 = lookup('changeplan.base_uri2')

    nginx::resource::server {
        "${domain_name}": www_root => '/usr/share/nginx/html/',
        raw_prepend => [
            'set_real_ip_from  130.211.0.0/16;',
            'set_real_ip_from  35.186.229.79;',
            'real_ip_header    X-Forwarded-For;',
            'real_ip_recursive on;',
            '#set vars to short_routes-cdr',
            'set $x_msisdn         \'-\';',
            'set $x_agente         \'-\';',
            'set $x_profile        \'-\';',
            'set $x_roaming        \'-\';',
            'set $x_imsi           \'-\';',
            'set $x_headers        \'-\';',
            'set $x_session        \'-\';',
            'set $x_returnurl      \'-\';',
            'set $x_trafic_type    \'-\';',
            'set $x_is_browser     \'0\';',
            'set $x_is_app         \'0\';',
            'set $x_is_blacklist   \'0\';',
            '#set vars to short_routes-cdr',
            'set $x_back_reply     \'-\';',
            'set $x_response_code  \'-\';',
            'set $x_status_user    \'-\';',
            'set $x_califica       \'-\';',
            'set $x_segmento       \'-\';',
            'set $x_adm_monto      \'-\';',
            '# Event DDR',
            'set $ddr_evt_uuid \'\';',
            'set $ddr_evt_msisdn \'\';',
            'set $ddr_evt_user_agent \'\';',
            'set $ddr_evt_source \'\';',
            'set $ddr_evt_event_class \'\';',
            'set $ddr_evt_event \'\';',
            'set $ddr_evt_target \'\';',
            'set $ddr_evt_target_url \'\';',
            'set $ddr_evt_action \'\';',
            'set $ddr_evt_requested_url \'\';',
            'set $ddr_evt_response_code \'\';',
            'add_header X-Frame-Options "SAMEORIGIN";',
            'add_header X-Content-Type-Options nosniff;',
            'add_header X-XSS-Protection "1; mode=block";',
        ],
        error_pages => {
            403 => '/forbidden.html',
        },
        #include_files => ['allowed_ip_ranges.conf'],

        use_default_location => false,
    }

    nginx::resource::location { "${changeplan_base_uri2}":
      ensure              => present,
      ssl                 => false,
      server              => "${domain_name}",
      location            => "~* ^/\${changeplan_base_uri2}",
      raw_prepend => [
          "set \$destination 'http://ecarrier.claro.com.co/changeplan/api/authentication';",
          "default_type 'text/html';",
          'content_by_lua_file /usr/local/openresty/scripts/events.lua;',
          'access_log /var/log/nginx/ecarrier.claro.com.co.access.events.cdr change_plan_event_ddr buffer=32k flush=1m;',
      ],
    }

    nginx::resource::location { "/${changeplan_base_uri2}/event":
        ensure                => present,
        location              => "/${changeplan_base_uri2}/event",
        server                => "${domain_name}",
        raw_prepend           => ["default_type 'text/html';",
                'content_by_lua_file /usr/local/openresty/scripts/events.lua;',
                'access_log /var/log/nginx/ecarrier.claro.com.co.access.events.cdr change_plan_event_ddr buffer=32k flush=1m;',
        ],
    }

    nginx::resource::location { "${changeplan_base_uri1}":
      ensure              => present,
      ssl                 => false,
      server              => "${domain_name}",
      location            => "/${changeplan_base_uri1}",
      location_custom_cfg_append => {
      'alias' => '/usr/share/nginx/html/;',
      'if' => '($http_x_forwarded_proto = \'http\'){
        rewrite ^ http://ecarrier.claro.com.co/changeplan/api/authentication;
      }',
      'try_files' => '$uri $uri/ index.html;',
      }
    }

    nginx::resource::location { "${changeplan_base_uri1}/home":
      ensure          => present,
      ssl             => false,
      server          => "${domain_name}",
      location        => "/${changeplan_base_uri1}/home",
      location_cfg_append => { 'rewrite' => "^ https://${domain_name}/${changeplan_base_uri1}/ permanent" },
    }

}
