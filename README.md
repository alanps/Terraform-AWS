terraform init: Baixa os arquivos necessários para conectar com a AWS.<br>
terraform plan: Mostra na tela uma prévia de tudo o que será criado ou alterado antes de aplicar de fato.<br>
terraform apply: Cria o servidor de fato na sua conta da AWS.<br>
terraform destroy: Exclui tudo o que foi criado por este código, evitando custos extras.<br>



Passo 1: Criar as Chaves na AWS (IAM)<br>
Nunca use as credenciais da sua conta principal (Root). Crie um usuário específico para o Terraform:<br>
- Acesse o console da AWS e busque por IAM (Identity and Access Management).
- No menu esquerdo, clique em Usuários (Users) e depois em Criar usuário.
- Defina um nome (ex: usuario-terraform) e avance.
- Na tela de permissões, selecione Anexar políticas diretamente e escolha AdministratorAccess (necessário para que o Terraform crie recursos).
- Finalize a criação do usuário.
- Clique no usuário criado, vá na aba Credenciais de segurança e clique em Criar chave de acesso.
- Selecione a opção CLI (Interface de Linha de Comando) e avance.
- Importante: Salve a Chave de acesso (Access Key) e a Chave secreta (Secret Key). Você só verá a chave secreta desta vez.


Passo 2: Configurar o Terraform<br>
A forma mais segura e profissional de conectar é instalando a AWS CLI no seu computador e configurando um perfil local. Isso evita que você coloque suas senhas direto no código (o que é um grande risco de segurança).<br>
- Baixe e instale a AWS CLI no seu sistema operacional.
- Abra o seu terminal ou prompt de comando e digite: "aws configure"
- O terminal vai pedir as credenciais:
   - AWS Access Key ID: Cole sua chave de acesso.
   - AWS Secret Access Key: Cole sua chave secreta.
   - Default region name: Digite a região padrão (ex: us-east-1).
   - Default output format: Pressione Enter (pode deixar em branco).
<br>Pronto! O Terraform vai ler automaticamente essas credenciais do seu computador quando você rodar o comando "terraform plan" ou "terraform apply".
