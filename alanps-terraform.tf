# Define o provedor de nuvem e a região onde a infraestrutura será criada
provider "aws" {
  region = "us-east-1"
}

# Busca automaticamente a AMI mais recente do Ubuntu 24.04 LTS
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # ID oficial da Canonical

  filter {
    name = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Cria uma chave SSH privada no seu computador e envia a pública para a AWS
resource "tls_private_key" "chave_privada" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "chave_ssh" {
  key_name   = "chave-terraform"
  public_key = tls_private_key.chave_privada.public_key_openssh
}

# Salva a chave privada gerada em um arquivo local na sua máquina (.pem) para uso manual se precisar
resource "local_file" "salvar_chave" {
  content         = tls_private_key.chave_privada.private_key_pem
  filename        = "${path.module}/chave-terraform.pem"
  file_permission = "0600" # Permissão de segurança necessária para chaves SSH
}

# Cria um Security Group liberando a porta 22 (SSH) para a internet
resource "aws_security_group" "libera_ssh" {
  name        = "libera_ssh_terraform"
  description = "Liberar acesso SSH"

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # Em produção, substitua pelo seu IP por segurança
  }

  # Porta 80: Permite tráfego HTTP
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Porta 443: Permite tráfego HTTPS seguro (SSL)
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1" # Permite que a máquina baixe atualizações na internet
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Cria a Instância EC2 e executa os comandos SSH nela
resource "aws_instance" "alanps2026" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t3.micro"
  key_name                    = aws_key_pair.chave_ssh.key_name
  vpc_security_group_ids      = [aws_security_group.libera_ssh.id]
  associate_public_ip_address = true # Garante que a máquina terá um IP público

  # Aplica etiquetas (tags) para identificar o recurso na nuvem
  tags = {
    Name = "MeuPrimeiroServidorIaC"
    Env  = "Desenvolvimento"
  }

  # Script de automação que roda no boot do Ubuntu
  user_data = <<-EOF
              #!/bin/bash
              # =================================================================
              # 1. OTMIZAÇÃO DE MEMÓRIA: Criar 2GB de SWAP (Crucial para t2.micro)
              # =================================================================
              fallocate -l 2G /swapfile
              chmod 600 /swapfile
              mkswap /swapfile
              swapon /swapfile
              echo '/swapfile none swap sw 0 0' >> /etc/fstab
              
              # Ajusta a tendência do Linux de usar SWAP (só usa se for muito necessário)
              sysctl vm.swappiness=10
              echo 'vm.swappiness=10' >> /etc/sysctl.conf

              # =================================================================
              # 2. INSTALAÇÃO DO DOCKER E DEPENDÊNCIAS
              # =================================================================
              apt-get update -y
              apt-get install -y ca-certificates curl gnupg lsb-release git

              install -m 0755 -d /etc/apt/keyrings
              curl -fsSL https://docker.com | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
              chmod a+r /etc/apt/keyrings/docker.gpg

              echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://docker.com \
              $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null

              apt-get update -y
              apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

              usermod -aG docker ubuntu

              # =================================================================
              # 3. INSTALAÇÃO DO DDEV E OTIMIZAÇÃO GLOBAL
              # =================================================================
              curl -fsSL https://ddev.com | bash

              # Otimizações globais do DDEV para economizar RAM:
              # - Desativa coleta de dados (instrumentation)
              # - OBRIGA o DDEV a não subir containers adicionais como Mailhog e phpMyAdmin se não pedir
              su - ubuntu -c "ddev config global --instrumentation-opt-in=false --omit-containers=mailhog,phpmyadmin"
              
              # DESABILITAR XDEBUG GLOBALMENTE (Adicione esta linha abaixo)
              su - ubuntu -c "ddev config global --xdebug-enabled=false"

              # Instala certficado ssh
              su - ubuntu -c "mkcert -install"

              # LIMITAR MEMÓRIA DO PHP GLOBALMENTE (Adicione estas linhas abaixo)
              # Cria a pasta de arquivos PHP globais do DDEV
              su - ubuntu -c "mkdir -p ~/.ddev/php"

              # Injeta o limite de 128M dentro do arquivo de configuração global
              su - ubuntu -c "cat << 'EOF' > ~/.ddev/php/limite-ram.ini
                [PHP]
                memory_limit = 128M
                EOF"

              su - ubuntu -c "ddev config --bind-all-interfaces"
              su - ubuntu -c "ddev start"

              EOF
}


resource "aws_eip" "ip_servidor" {
  domain = "vpc"

  tags = {
    Name = "IPServidorAlan"
  }
}

# Elastic IP
resource "aws_eip_association" "associar_ip" {
  instance_id   = aws_instance.alanps2026.id
  allocation_id = aws_eip.ip_servidor.id
}

# Mostra o IP da máquina no terminal quando terminar de criar
output "ip_publico" {
  value       = aws_eip.ip_servidor.public_ip
  description = "IP público fixo do servidor"
}

