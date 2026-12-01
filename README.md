# DCC042 — Laboratório de Segurança e Protocolos TCP/IP (UFJF)

Repositório da atividade prática da disciplina **Redes de Computadores (DCC042)** do Departamento de Ciência da Computação da **Universidade Federal de Juiz de Fora (UFJF)**, ministrada pelo Prof. Alex Borges Vieira.

O objetivo deste projeto é disponibilizar um ambiente de laboratório **100% isolado e reproduzível** rodando nativamente no **WSL2 com Ubuntu** (via Linux Network Namespaces — `ip netns` — e bridge virtual `br-dcc042`), permitindo estudar na prática o funcionamento do cache ARP, o estabelecimento de conexões TCP (*3-way handshake*) e os mecanismos de proteção do kernel Linux (`tcp_syncookies` e `tcp_max_syn_backlog`).

> **Aviso Acadêmico:** Todo o ambiente opera exclusivamente em uma rede virtual local isolada (`192.168.100.0/24`), sem roteamento para redes externas, com finalidade estritamente educacional.

---

## Topologia do Ambiente

O laboratório reproduz o cenário de 3 máquinas proposto em aula dentro de uma única instância do Ubuntu no WSL2:

```mermaid
flowchart TB
    subgraph WSL2["WSL2 — Ubuntu (Rede Isolada 192.168.100.0/24)"]
        BR["Bridge Virtual br-dcc042\nGateway: 192.168.100.1/24"]

        H["host (Machine 1)\n192.168.100.122\nMAC: 02:42:ac:10:00:22\nCliente / Observador"]
        N2["node2 (Machine 2)\n192.168.100.123\nMAC: 02:42:ac:10:00:23\nNó de Testes"]
        T["target (Machine 3)\n192.168.100.124\nMAC: 02:42:ac:10:00:24\nServidor Telnet (23) + sysctl"]

        H <-->|"veth-host"| BR
        N2 <-->|"veth-node2"| BR
        T <-->|"veth-target"| BR
    end
```

| Máquina (Slide) | Namespace | Endereço IP | Endereço MAC | Papel no Laboratório |
| :--- | :--- | :--- | :--- | :--- |
| Machine 1 (Host) | `host` | `192.168.100.122` | `02:42:ac:10:00:22` | Cliente legítimo (`ping`, `telnet`) e observador |
| Machine 2 | `node2` | `192.168.100.123` | `02:42:ac:10:00:23` | Execução das ferramentas de teste da aula (`netwox`) |
| Machine 3 | `target` | `192.168.100.124` | `02:42:ac:10:00:24` | Servidor alvo com serviço Telnet (`openbsd-inetd`) e captura `tcpdump` |
| Gateway | `br-dcc042` | `192.168.100.1` | *(dinâmico)* | Switch virtual (bridge Linux L2) |

---

## Estrutura do Repositório

```text
.
├── README.md                        # Documentação principal e instruções de uso
├── docs/
│   ├── relatorio-tecnico.md         # Análise teórica e respostas às perguntas dos slides
│   └── roteiro-screencast.md        # Roteiro passo a passo para gravação do vídeo
└── scripts/
    ├── install-deps.sh              # Instala pacotes necessários no Ubuntu (WSL2)
    ├── lab-up.sh                    # Cria a bridge virtual e os 3 namespaces isolados
    ├── lab-status.sh                # Mostra IPs, MACs, tabelas ARP, sysctl e netstat
    ├── setup-target-telnet.sh       # Inicia Telnet no target e alterna modo didático/protegido
    ├── enter.sh                     # Abre shell colorido dentro de um namespace
    └── lab-down.sh                  # Encerra processos e remove namespaces e bridge
```

---

## Pré-requisitos

- **Windows com WSL2** rodando **Ubuntu** (verifique com `wsl -l -v` no PowerShell).
- Permissão `sudo` dentro do Ubuntu.

---

## Como Executar o Laboratório

Dentro do terminal **Ubuntu (WSL2)**, navegue até a pasta do projeto:

```bash
cd /mnt/c/dev/projects/college/atividade03_redes
chmod +x scripts/*.sh
```

### 1. Instalar dependências (apenas na primeira vez)

```bash
sudo ./scripts/install-deps.sh
```

### 2. Subir a topologia de 3 máquinas isoladas

```bash
sudo ./scripts/lab-up.sh
sudo ./scripts/lab-status.sh
```

### 3. Abrir 3 terminais (um para cada máquina)

Em 3 abas ou painéis separados do Windows Terminal:

```bash
# Terminal 1 — Machine 1 (Host)
sudo ./scripts/enter.sh host

# Terminal 2 — Machine 2 (Testes)
sudo ./scripts/enter.sh node2

# Terminal 3 — Machine 3 (Target / Servidor)
sudo ./scripts/enter.sh target
```

### 4. Preparar o servidor para a Tarefa 2 (Telnet + parâmetros TCP)

Para iniciar o serviço Telnet (porta 23) isoladamente no namespace `target` e configurar os parâmetros indicados nos slides (`tcp_syncookies=0` e `tcp_max_syn_backlog=256`):

```bash
sudo ./scripts/setup-target-telnet.sh didatico
```

Para comparar com a proteção padrão do Ubuntu habilitada (`tcp_syncookies=1`):

```bash
sudo ./scripts/setup-target-telnet.sh protegido
```

### 5. Desmontar o laboratório ao finalizar

```bash
sudo ./scripts/lab-down.sh
```

---

## Documentação Complementar

- [Relatório Técnico e Respostas aos Slides](docs/relatorio-tecnico.md)
- [Roteiro de Gravação do Screencast](docs/roteiro-screencast.md)
