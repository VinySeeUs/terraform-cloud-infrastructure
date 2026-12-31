# Infraestrutura no Google Cloud com Terraform

[English version](README.md)

Rede, máquinas virtuais, armazenamento e permissões no Google Cloud, descritos em código. Os mesmos módulos montam dois ambientes: um bem pequeno, para desenvolvimento, e um exemplo mais completo de produção.

> **Situação: validado, não implantado.** O código foi verificado, testado e simulado em um computador, sem conta do Google. Nenhum recurso foi criado na nuvem, então o que só aparece em uma implantação real não foi verificado.

## Arquitetura

```mermaid
flowchart LR
  admin([Administrador]) -->|SSH, após login do Google| iap[Identity-Aware Proxy]
  visitor([Visitante]) -->|porta 80, só endereços permitidos| web
  subgraph vpc [VPC, exemplo de produção]
    subgraph public [Sub-rede pública]
      web[VM web<br>nginx]
    end
    subgraph private [Sub-rede privada]
      app[VM da aplicação<br>sem endereço na internet]
    end
    nat[Cloud NAT]
  end
  iap --> web & app
  web -->|porta 8080| app
  app -->|só atualizações| nat --> internet([Internet])
  web & app -->|só leitura| bucket[(Bucket privado)]
  web & app -->|CPU| alert[Cloud Monitoring<br>alerta por e-mail]
```

| Módulo | O que cria |
| --- | --- |
| `networking` | VPC, sub-redes pública e privada, regras de firewall e, se desejado, Cloud NAT |
| `compute` | Uma VM, com endereço na internet e cópias diárias do disco opcionais |
| `storage` | Um bucket privado que guarda versões antigas dos arquivos |
| `iam` | A identidade das VMs, que só pode escrever logs |
| `monitoring` | Um alerta por e-mail de CPU alta |

| | `dev` | `prod` |
| --- | --- | --- |
| VMs | 1 `e2-micro` privada | 1 `e2-small` pública e 1 privada |
| Saída para a internet | Nenhuma | Cloud NAT |
| Cópias diárias do disco | Não | Guardadas por 7 dias |
| Proteção contra exclusão | Não | Sim |
| Alerta de CPU | Não | Sim, quando há um e-mail |
| Versões antigas dos arquivos | 7 dias | 90 dias |
| Recursos na simulação | 13 | 26 |

A VM da aplicação está pronta para receber uma, mas nenhuma vem instalada.

## Como verificar, sem conta e sem custo

É preciso ter Docker e Bash (no Windows, o Git Bash).

```bash
bash scripts/check.sh
```

O script confere o formato, valida cada pasta, roda 12 testes e simula as três configurações. A simulação roda **sem internet e com uma credencial falsa**, em uma cópia do projeto, e por isso não consegue criar nada. A última saída está em [docs/check-output.txt](docs/check-output.txt).

Os testes também foram testados: abrir o SSH a todos, expor a aplicação a todas as VMs, deixar o bucket se tornar público, dar um endereço na internet à VM e desligar a inicialização segura foram experimentados em uma cópia, e os cinco casos foram detectados.

## Como criar de verdade

**Isto pode custar dinheiro, principalmente o `prod`**: NAT, endereços fixos, VMs, cópias de disco e registro de tráfego são pagos. Estime antes na [calculadora do Google Cloud](https://cloud.google.com/products/calculator) e crie um alerta de orçamento. O `dev` foi pensado para o nível gratuito, que cobre uma `e2-micro` por conta de faturamento em algumas regiões dos EUA. Se você já usa uma, a segunda é paga.

É preciso ter o [Terraform](https://developer.hashicorp.com/terraform/install) 1.10 ou mais novo, a [CLI gcloud](https://cloud.google.com/sdk/docs/install) e um projeto com faturamento.

**1. Entre na conta.** Nenhum arquivo de chave é necessário:

```bash
gcloud auth application-default login
```

**2. Crie o bucket do estado**, uma única vez:

```bash
cd bootstrap
terraform init
terraform apply -var project_id=SEU_PROJETO
```

**3. Crie um ambiente:**

```bash
cd ../environments/dev
cp terraform.tfvars.example terraform.tfvars      # seu projeto e sua conta
cp gcs.tfbackend.example gcs.tfbackend            # o nome do bucket do estado
terraform init -backend-config=gcs.tfbackend
terraform plan -out=dev.tfplan                    # leia antes de continuar
terraform apply dev.tfplan
```

**4. Veja o que existe:**

```bash
terraform output
terraform state list
gcloud compute instances list
gcloud compute firewall-rules list
```

**5. Remova:**

```bash
terraform plan -destroy     # mostra o que será apagado
terraform destroy
```

O `prod` recusa isso de propósito. Antes, coloque `deletion_protection = false` nas duas VMs e rode `terraform apply`. Um bucket com arquivos também precisa ser esvaziado, incluindo as versões antigas. As cópias de disco já feitas permanecem e continuam custando: veja com `gcloud compute snapshots list`. O bucket do estado também é protegido, porque perdê-lo é perder o controle de tudo.

## Como funciona

**Por que Terraform.** O código diz como a infraestrutura deve ser, e o Terraform descobre o que falta. As mudanças podem ser revisadas antes de acontecer, e um ambiente pode ser refeito do mesmo jeito.

**Módulos.** Um módulo é uma pasta com entradas (`variables.tf`), recursos (`main.tf`) e resultados (`outputs.tf`). `dev` e `prod` usam os mesmos módulos com valores diferentes, e uma correção chega aos dois.

**Estado.** O Terraform anota o que criou em um arquivo chamado estado. Aqui ele fica em um bucket, para a equipe usar o mesmo, e as versões antigas permitem recuperar. Ele pode conter dados sensíveis, então poucas pessoas devem conseguir ler.

**Bloqueio.** Se duas pessoas aplicassem mudanças ao mesmo tempo, uma poderia sobrescrever o registro da outra. O GCS bloqueia o estado durante cada mudança, e a segunda pessoa recebe um erro.

**Nomes e labels.** Os nomes seguem `projeto-ambiente-função`, como `portfolio-dev-app`. Todo recurso que aceita labels recebe `project`, `environment` e `managed_by`, úteis para separar os custos.

## Segurança

- Nenhuma chave, senha ou ID de projeto no código. O `.gitignore` deixa de fora os valores reais, o estado e os arquivos de credencial.
- SSH só pelo Identity-Aware Proxy, e só para quem está em `admin_members`, em cada VM.
- A porta 80 fica fechada até `web_source_ranges` dizer quem pode usar. O site de exemplo não tem HTTPS: um real deve usar um balanceador com certificado.
- As VMs têm identidade própria, que escreve logs e lê um bucket. Papéis básicos, como Editor, são recusados.
- O bucket não pode se tornar público, nem por engano.
- Trivy, em 31 de dezembro de 2026: nenhum apontamento alto ou crítico. Os médios e baixos foram aceitos: pedem registro de tráfego em todas as sub-redes e chaves de criptografia próprias, que aumentam o custo (o Google já criptografa os dados), e mudanças nas regras padrão de firewall e no acesso da sub-rede pública às APIs do Google, que este desenho não precisa.

## Solução de problemas

| Mensagem | O que fazer |
| --- | --- |
| `could not find default credentials` | Rode `gcloud auth application-default login` |
| `Backend initialization required` | Rode `terraform init -backend-config=gcs.tfbackend` |
| `Error acquiring the state lock` | Alguém está aplicando uma mudança: espere. Só se tiver certeza de que não há ninguém, use `terraform force-unlock ID` |
| `API has not been used in project` | Rode o `bootstrap` antes e espere alguns minutos |
| `Error 403` | Falta uma permissão para a sua conta no projeto |
| `Error 409: already exists` | O nome já existe. Troque `name` ou traga o recurso com `terraform import` |
| O SSH pelo IAP não abre | Veja se você está em `admin_members`. Quem é de fora do projeto também precisa de permissão para ver as VMs |
| Uma VM privada não instala pacotes | É o esperado no `dev`, que não tem NAT |
| A simulação mostra mudanças que você não fez | Alguém mudou à mão. Decida qual versão é a certa antes de aplicar |
