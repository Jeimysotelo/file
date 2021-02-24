class change_plan_frontend::files {
   $source_base = "puppet:///modules/${module_name}"
   ensure_resource('file', ['/usr/share/nginx',],{'ensure' => 'directory'})

   file { '/usr/share/nginx/html/assets':
     ensure  => directory,
     source  => "${source_base}/html/assets",
     purge   => true,
     recurse => true,
     owner   => 'nginx',
     group   => 'nginx',
     mode    => '0644',
     seluser => 'system_u',
     seltype => 'httpd_sys_content_t',
   }

   file { "/usr/share/nginx/html/${changeplan_base_uri1}":
     ensure  => directory,
     source  => "${source_base}/html/${changeplan_base_uri1}",
     purge   => true,
     recurse => true,
     owner   => 'nginx',
     group   => 'nginx',
     mode    => '0644',
     seluser => 'system_u',
     seltype => 'httpd_sys_content_t',
   }

   file { '/usr/local/openresty/scripts':
     ensure  => directory,
     source  => "${source_base}/scripts",
     purge   => true,
     recurse => true,
     owner   => 'nginx',
     group   => 'nginx',
     mode    => '0755',
     #require => File['/usr/local/openresty'],
     notify  => [
       Service['nginx'],
     ],
   }

   file { '/usr/local/lib/lua':
     ensure  => directory,
     source  => "${source_base}/lua",
     purge   => true,
     recurse => true,
     owner   => 'nginx',
     group   => 'nginx',
     mode    => '0644',
     #require => File['/usr/local/openresty'],
     notify  => [
       Service['nginx'],
     ],
   }
}
