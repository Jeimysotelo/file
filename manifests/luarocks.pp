define odatos_frontend::luarocks() {
  exec { "luarocks_${name}":
    path        => "/usr/bin",
    command     => "luarocks install ${name}",
  }
}
