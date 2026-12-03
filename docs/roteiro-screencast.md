# Roteiro Completo para Gravação do Screencast (Slide 31)

Este roteiro apresenta a **ordem exata** das etapas, os comandos de preparação/diagnóstico em cada terminal, o **mapeamento exato dos valores do nosso laboratório** para os campos dos Slides 12 e 28, e os **comentários sugeridos** para cada pausa do vídeo.

---

## Tabela de Referência Rápida (Valores do Nosso Laboratório)

Use esta tabela para preencher os campos indicados nos slides do professor durante a gravação:

| Campo no Slide do Professor | Valor Exato no Nosso Lab |
| :--- | :--- |
| Interface de rede (`-d`) | `eth0` |
| `<IP DO GATEWAY (FINAL 1)>` | `192.168.100.1` |
| IP do `host` (Machine 1) | `192.168.100.122` |
| MAC do `host` (Machine 1) | `02:42:ac:10:00:22` |
| IP do `node2` (Machine 2) | `192.168.100.123` |
| `<IP DA VITIMA>` (`target` / Machine 3) | `192.168.100.124` |
| `<MAC DA VITIMA>` (`target` / Machine 3) | `02:42:ac:10:00:24` |
| Porta Telnet (Slide 28) | `23` |

---

## Fase 0 — Preparação (Antes de Apertar "Gravar")

1. Abra o **Windows Terminal** no perfil **Ubuntu-24.04 (WSL2)** e suba o ambiente:
   ```bash
   cd /mnt/c/dev/projects/college/atividade03_redes
   sudo ./scripts/lab-up.sh
   ```
2. Divida a tela do Windows Terminal em **3 painéis lado a lado** (atalho: `Alt + Shift + +`) e execute um comando em cada painel:
   - **Painel 1 (Esquerda — Verde `host`):**
     ```bash
     cd /mnt/c/dev/projects/college/atividade03_redes && sudo ./scripts/enter.sh host
     ```
   - **Painel 2 (Centro — Amarelo `node2`):**
     ```bash
     cd /mnt/c/dev/projects/college/atividade03_redes && sudo ./scripts/enter.sh node2
     ```
   - **Painel 3 (Direita — Vermelho `target`):**
     ```bash
     cd /mnt/c/dev/projects/college/atividade03_redes && sudo ./scripts/enter.sh target
     ```
3. Limpe os 3 terminais com `clear` e aumente a fonte (`Ctrl + +`) para ficar legível na gravação.

---

## Bloco 1 — Introdução e Apresentação do Ambiente (≈ 45s)

### Passo 1.1 — Mostrar os IPs e MACs das 3 máquinas
- **No Painel 1 (`host`):**
  ```bash
  ip -br addr show eth0 && ip -br link show eth0
  ```
- **No Painel 2 (`node2`):**
  ```bash
  ip -br addr show eth0 && ip -br link show eth0
  ```
- **No Painel 3 (`target`):**
  ```bash
  ip -br addr show eth0 && ip -br link show eth0
  ```

### Pausa e Comentário 1
> "Olá! Neste vídeo vou apresentar o laboratório de vulnerabilidades e mecanismos de defesa do TCP/IP da disciplina DCC042. Montamos o ambiente no Ubuntu (WSL2) usando Linux Network Namespaces (`ip netns`) conectados por uma bridge virtual (`br-dcc042`, gateway `192.168.100.1`). Assim temos 3 máquinas de rede totalmente isoladas: `host` (`.122`), `node2` (`.123`) e `target` (`.124`), cada uma com seu próprio IP, MAC, tabela ARP e pilha TCP."

---

## Bloco 2 — Tarefa 1: Comportamento do Cache ARP (≈ 2 min)

### Passo 2.1 — Verificar que o cache ARP do `target` está vazio
- **No Painel 3 (`target`):**
  ```bash
  arp -n
  ```

### Pausa e Comentário 2
> "Na Tarefa 1, vamos observar o comportamento do cache ARP. Primeiro conferimos com `arp -n` no `target` que a tabela ARP ainda não possui nenhuma entrada."

### Passo 2.2 — Executar o comando do Slide 12 com o cache ainda vazio
- **No Painel 2 (`node2`):** execute o comando do **Slide 12** substituindo os campos pela tabela acima:
  - interface: `eth0`
  - `<MAC DA VITIMA>`: `02:42:ac:10:00:24`
  - `<IP DO GATEWAY (FINAL 1)>`: `192.168.100.1` *(ou `192.168.100.122` se quiser testar com o `host`)*
  - `<IP DA VITIMA>`: `192.168.100.124`
- **No Painel 3 (`target`):** cheque novamente o cache ARP:
  ```bash
  arp -n
  ```

### Pausa e Comentário 3
> "Como podemos ver no `arp -n`, o cache da máquina `target` não sofreu nenhuma alteração. Isso ocorre porque, por padrão no kernel Linux, respostas ARP não solicitadas são ignoradas quando ainda não existe uma entrada prévia para aquele IP na tabela."

### Passo 2.3 — Popular o cache ARP com `ping`
- **No Painel 3 (`target`):** envie um `ping` para o Gateway `192.168.100.1` *(ou para o `host` `192.168.100.122`, usando o mesmo IP que você colocou no passo anterior)* e verifique o cache:
  ```bash
  ping -c 2 192.168.100.1
  arp -n
  ```

### Pausa e Comentário 4
> "Agora, após o `ping`, a máquina `target` realizou a resolução ARP legítima e registrou o endereço MAC real do gateway na sua tabela ARP."

### Passo 2.4 — Repetir o comando do Slide 12 e verificar a mudança
- **No Painel 2 (`node2`):** pressione seta para cima (`↑`) e execute novamente o mesmo comando do Slide 12.
- **No Painel 3 (`target`):** verifique o cache novamente:
  ```bash
  arp -n
  ```

### Pausa e Comentário 5 (Conclusão da Tarefa 1 — Slide 15)
> "Desta vez, como a entrada já existia no cache ARP do `target`, o endereço MAC associado ao IP `192.168.100.1` foi alterado para `0c:0c:0c:0c:0c:0c`. Isso comprova na prática a conclusão do Slide 15: em Linux com configuração padrão, a alteração só tem efeito quando o cache já contém uma entrada ativa para o endereço alvo."

---

## Bloco 3 — Tarefa 2: Serviço Telnet, Fila TCP e `tcp_syncookies` (≈ 3 min)

### Passo 3.1 — Iniciar o serviço Telnet e ajustar os parâmetros do kernel
- **Em um terminal fora dos namespaces** *(ou abra uma 4ª aba no Ubuntu)*, execute:
  ```bash
  cd /mnt/c/dev/projects/college/atividade03_redes
  sudo ./scripts/setup-target-telnet.sh didatico
  ```
- **No Painel 3 (`target`):** mostre as portas abertas e os valores atuais do `sysctl`:
  ```bash
  netstat -na
  sysctl net.ipv4.tcp_syncookies net.ipv4.tcp_max_syn_backlog
  ```

### Pausa e Comentário 6 (Resposta ao "Por que?" do Slide 26)
> "Na Tarefa 2, iniciamos o serviço Telnet (`openbsd-inetd`) na porta 23 do `target`, confirmado em `LISTEN` pelo `netstat -na`. Também fizemos dois ajustes de kernel via `sysctl`: desabilitamos `tcp_syncookies` (mudando para `0`), porque o Ubuntu já traz essa proteção ativa por padrão para evitar alocação de memória na fila SYN, e reduzimos `tcp_max_syn_backlog` de `1024` para `256` para diminuir o buffer da fila de conexões semi-abertas e tornar o esgotamento visível rapidamente."

### Passo 3.2 — Testar acesso Telnet legítimo antes do experimento
- **No Painel 1 (`host`):** conecte no Telnet do `target` para provar que está funcionando normalmente:
  ```bash
  telnet 192.168.100.124
  ```
  *(Assim que aparecer o banner `Connected to 192.168.100.124` / prompt `login:`, pressione `Ctrl + ]`, digite `quit` e aperte `Enter`.)*

### Pausa e Comentário 7
> "Como acabamos de ver, a partir do `host` conseguimos conectar normalmente na porta 23 do `target`."

### Passo 3.3 — Capturar pacotes com `tcpdump` e observar o estado `SYN_RECV`
- **No Painel 3 (`target`):** inicie a captura dos primeiros 20 pacotes TCP na porta 23:
  ```bash
  tcpdump -nn -i eth0 tcp port 23 -c 20
  ```
- **No Painel 2 (`node2`):** execute o comando do **Slide 28** apontando para:
  - IP (`-i`): `"192.168.100.124"`
  - Porta (`-p`): `"23"`
- **No Painel 3 (`target`):** assim que o `tcpdump` terminar de listar os 20 pacotes, mostre as conexões pendentes:
  ```bash
  netstat -na | head -n 25
  netstat -na | grep -c SYN_RECV
  ```

### Pausa e Comentário 8
> "Na saída do `tcpdump`, observamos o `target` recebendo múltiplos pacotes `SYN` (`Flags [S]`) de origens diferentes e respondendo a cada um com `SYN-ACK` (`Flags [S.]`), sem nunca receber o `ACK` final do 3-way handshake. No `netstat -na`, vemos dezenas de conexões acumuladas no estado `SYN_RECV`, ocupando a fila TCP."

### Passo 3.4 — Tentar conectar via Telnet durante a saturação da fila
- **No Painel 1 (`host`):** *(com o teste ainda rodando no `node2`)* tente conectar novamente:
  ```bash
  telnet 192.168.100.124
  ```
  *(Aguarde alguns segundos mostrando que a conexão fica travada em `Trying 192.168.100.124...` ou demora muito, depois cancele com `Ctrl + C`.)*
- **No Painel 2 (`node2`):** interrompa o teste com `Ctrl + C`.

### Pausa e Comentário 9 (Conclusão da Tarefa 2 — Slide 30)
> "Com a fila de conexões semi-abertas saturada e sem `tcp_syncookies`, o `host` legítimo não consegue estabelecer a conexão Telnet rapidamente — caracterizando a negação de serviço na camada de transporte e, indiretamente, na aplicação."

### Passo 3.5 — Reativar a proteção padrão do Ubuntu e encerrar
- **Na aba principal do Ubuntu:** reative a proteção e desmonte o laboratório:
  ```bash
  sudo ./scripts/setup-target-telnet.sh protegido
  sudo ./scripts/lab-down.sh
  ```

### Pausa e Comentário 10 (Encerramento + pergunta sobre o Windows)
> "Por fim, reativamos `tcp_syncookies=1`, que é o mecanismo nativo do Ubuntu para mitigar esse cenário sem esgotar a fila SYN. E respondendo à pergunta do Slide 30: sim, o Windows também possui proteção equivalente na sua pilha TCP/IP, através do mecanismo `SynAttackProtect` e gerenciamento dinâmico de backlog, que reduz retransmissões de `SYN-ACK` e adia a alocação completa de recursos quando detecta excesso de conexões semi-abertas. Obrigado!"
