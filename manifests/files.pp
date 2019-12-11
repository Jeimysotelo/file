class change_plan_frontend::files {
   $source_base = "puppet:///modules/${module_name}"
   ensure_resource('file', [
         '/usr/share/nginx',
         ],
        {
        'ensure' => 'directory'
        }
    )
   
   file { '/usr/share/nginx/html/':
     ensure  => directory,
     source  => "${source_base}/html",
     purge   => true,
     recurse => true,
     owner   => 'nginx',
     group   => 'nginx',
     mode    => '0644',
     seluser => 'system_u',
     seltype => 'httpd_sys_content_t',
   }

   file { '/usr/share/nginx/modules':
     ensure  => directory,
     source  => "${source_base}/modules",
     purge   => true,
     recurse => true,
     owner   => 'nginx',
     group   => 'nginx',
     mode    => '0644',
     seluser => 'system_u',
     seltype => 'httpd_sys_content_t',
   }
}