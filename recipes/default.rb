# rhel 6 / 7
if node['platform_family'] == 'rhel' && node['platform_version'] =~ /^[67]\./
  el_version   = node['platform_version'].split('.').first
  gpg_key_id   = '3812E46CD5C4E4A6'
  gpg_key_url  = "https://dl.deceptionlogic.net/public/deception-agent/cfg/gpg/gpg.#{gpg_key_id}.key"
  gpg_key_path = '/etc/pki/rpm-gpg/RPM-GPG-KEY-deception-agent'
  repo_staging = ::File.join(Chef::Config[:file_cache_path], 'deception-logic-deception-agent.repo')
  repo_path    = '/etc/yum.repos.d/deception-logic-deception-agent.repo'

  package 'yum-utils'
  package 'pygpgme'
  package 'gnupg2'

  remote_file gpg_key_path do
    source gpg_key_url
    owner 'root'
    group 'root'
    mode '0644'
  end

  # Only trust the key file if it contains exactly the expected key.
  execute 'verify_gpg_key' do
    command <<-CMD
      set -e
      out=$(gpg --batch --quiet --with-colons --with-fingerprint '#{gpg_key_path}' 2>/dev/null)
      [ "$(echo "$out" | grep -c '^pub:')" -eq 1 ]
      echo "$out" | grep -Eq '^fpr:+[0-9A-F]*#{gpg_key_id}:'
    CMD
  end

  execute 'add_gpg_key' do
    command "/bin/rpm --import '#{gpg_key_path}'"
    not_if "/bin/rpm -q gpg-pubkey-#{gpg_key_id[-8..-1].downcase}"
  end

  remote_file repo_staging do
    source "https://dl.deceptionlogic.net/public/deception-agent/cfg/setup/config.rpm.txt?codename=#{el_version}&distro=el"
  end

  # Install the repo with package signature checking enforced and the
  # signing key pinned to the verified local copy.
  ruby_block 'add_repo' do
    block do
      out = []
      in_gpgkey = false
      ::File.readlines(repo_staging).each do |line|
        if in_gpgkey && line =~ /^\s+\S/
          next
        end
        in_gpgkey = false
        if line =~ /^\s*gpgkey\s*=/
          in_gpgkey = true
          next
        end
        next if line =~ /^\s*gpgcheck\s*=/
        out << line.rstrip
        if line =~ /^\s*\[.+\]\s*$/
          out << 'gpgcheck=1'
          out << "gpgkey=file://#{gpg_key_path}"
        end
      end
      raise "No repository sections found in #{repo_staging}" unless out.include?('gpgcheck=1')
      ::File.open(repo_path, 'w', 0644) { |f| f.puts(out) }
    end
  end

  execute 'install deception-agent' do
    command '/usr/bin/yum install -y deception-agent'
  end

  directory '/etc/deceptionlogic/' do
    path '/etc/deceptionlogic/'
    owner 'root'
    group 'root'
    mode '0755'
  end

  template 'deception-agent configuration file' do
    source 'agent.conf.erb'
    path "/etc/deceptionlogic/agent.conf"
    owner 'root'
    group 'root'
    mode '0600'
  end

  service 'deception-agent' do
    action [:enable,:start]
  end
end

# jessie
if node['platform'] == 'debian' && node['platform_version'].match(/8.*/)
  
  execute 'update_cache' do
    command "/usr/bin/apt-get update"
  end
  
  package 'apt-transport-https'
  package 'debian-keyring'
  package 'debian-archive-keyring'

  execute 'add_gpg_key' do
    command "/usr/bin/curl -1sLf 'https://dl.deceptionlogic.net/public/deception-agent/cfg/gpg/gpg.3812E46CD5C4E4A6.key' | apt-key add -"
  end
  execute 'add_repo' do
    command "/usr/bin/curl -1sLf 'https://dl.deceptionlogic.net/public/deception-agent/cfg/setup/config.deb.txt?codename=jessie&distro=debian' > /etc/apt/sources.list.d/deception-logic-deception-agent.list"
  end
  execute 'update_cache' do
    command '/usr/bin/apt-get update'
  end
  package 'deception-agent'

  directory '/etc/deceptionlogic/' do
    path '/etc/deceptionlogic/'
    owner 'root'
    group 'root'
    mode '0755'
  end

  template 'deception-agent configuration file' do
    source 'agent.conf.erb'
    path "/etc/deceptionlogic/agent.conf"
    owner 'root'
    group 'root'
    mode '0600'
  end

  service 'deception-agent' do
    action [:enable,:start]
  end
end

# stretch
if node['platform'] == 'debian' && node['platform_version'].match(/9.*/)

  execute 'update_cache' do
    command '/usr/bin/apt-get update'
  end

  package 'apt-transport-https'
  package 'debian-keyring'
  package 'debian-archive-keyring'

  execute 'add_gpg_key' do
    command "/usr/bin/curl -1sLf 'https://dl.deceptionlogic.net/public/deception-agent/cfg/gpg/gpg.3812E46CD5C4E4A6.key' | apt-key add -"
  end
  execute 'add_repo' do
    command "/usr/bin/curl -1sLf 'https://dl.deceptionlogic.net/public/deception-agent/cfg/setup/config.deb.txt?codename=stretch&distro=debian' > /etc/apt/sources.list.d/deception-logic-deception-agent.list"
  end
  execute 'update_cache' do
    command '/usr/bin/apt-get update'
  end
  package 'deception-agent'

  directory '/etc/deceptionlogic/' do
    path '/etc/deceptionlogic/'
    owner 'root'
    group 'root'
    mode '0755'
  end

  template 'deception-agent configuration file' do
    source 'agent.conf.erb'
    path "/etc/deceptionlogic/agent.conf"
    owner 'root'
    group 'root'
    mode '0600'
  end

  service 'deception-agent' do
    action [:enable,:start]
  end
end

# trusty 14.04
if node['platform'] == 'ubuntu' && node['platform_version'] == '14.04'

  execute 'update_cache' do
    command "/usr/bin/apt-get update"
  end

  execute 'install_dependencies' do
    command "/usr/bin/apt-get install -y apt-transport-https debian-keyring debian-archive-keyring"
  end

  execute 'add_gpg_key' do
    command "/usr/bin/curl -1sLf 'https://dl.deceptionlogic.net/public/deception-agent/cfg/gpg/gpg.3812E46CD5C4E4A6.key' | apt-key add -"
  end

  execute 'add_repo' do
    command "/usr/bin/curl -1sLf 'https://dl.deceptionlogic.net/public/deception-agent/cfg/setup/config.deb.txt?codename=trusty&distro=ubuntu' > /etc/apt/sources.list.d/deception-logic-deception-agent.list"
  end
  execute 'update_cache' do
    command "/usr/bin/apt-get update"
  end
  package 'deception-agent'

  directory '/etc/deceptionlogic/' do
    path '/etc/deceptionlogic/'
    owner 'root'
    group 'root'
    mode '0755'
  end

  template 'deception-agent configuration file' do
    source 'agent.conf.erb'
    path "/etc/deceptionlogic/agent.conf"
    owner 'root'
    group 'root'
    mode '0600'
  end

  service 'deception-agent' do
    action [:enable,:start]
  end
end

# xenial
if node['platform'] == 'ubuntu' && node['platform_version'] == '16.04'

  execute 'update_cache' do
    command "/usr/bin/apt-get update"
  end

  package 'apt-transport-https'
  package 'debian-keyring'
  package 'debian-archive-keyring'

  execute 'add_gpg_key' do
    command "/usr/bin/curl -1sLf 'https://dl.deceptionlogic.net/public/deception-agent/cfg/gpg/gpg.3812E46CD5C4E4A6.key' | apt-key add -"
  end

  execute 'add_repo' do
    command "/usr/bin/curl -1sLf 'https://dl.deceptionlogic.net/public/deception-agent/cfg/setup/config.deb.txt?codename=xenial&distro=ubuntu' > /etc/apt/sources.list.d/deception-logic-deception-agent.list"
  end
  execute 'update_cache' do
    command "/usr/bin/apt-get update"
  end
  package 'deception-agent'

  directory '/etc/deceptionlogic/' do
    path '/etc/deceptionlogic/'
    owner 'root'
    group 'root'
    mode '0755'
  end

  template 'deception-agent configuration file' do
    source 'agent.conf.erb'
    path "/etc/deceptionlogic/agent.conf"
    owner 'root'
    group 'root'
    mode '0600'
  end

  service 'deception-agent' do
    action [:enable,:start]
  end
end

# artful
if node['platform'] == 'ubuntu' && node['platform_version'] == '17.10'
  
  execute 'update_cache' do
    command "/usr/bin/apt-get update"
  end

  package 'apt-transport-https'
  package 'debian-keyring'
  package 'debian-archive-keyring'

  execute 'add_gpg_key' do
    command "/usr/bin/curl -1sLf 'https://dl.deceptionlogic.net/public/deception-agent/cfg/gpg/gpg.3812E46CD5C4E4A6.key' | apt-key add -"
  end

  execute 'add_repo' do
    command "/usr/bin/curl -1sLf 'https://dl.deceptionlogic.net/public/deception-agent/cfg/setup/config.deb.txt?codename=artful&distro=ubuntu' > /etc/apt/sources.list.d/deception-logic-deception-agent.list"
  end
  execute 'update_cache' do
    command "/usr/bin/apt-get update"
  end
  package 'deception-agent'

  directory '/etc/deceptionlogic/' do
    path '/etc/deceptionlogic/'
    owner 'root'
    group 'root'
    mode '0755'
  end

  template 'deception-agent configuration file' do
    source 'agent.conf.erb'
    path "/etc/deceptionlogic/agent.conf"
    owner 'root'
    group 'root'
    mode '0600'
  end

  service 'deception-agent' do
    action [:enable,:start]
  end
end
