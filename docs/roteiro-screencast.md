# Roteiro para Gravação do Screencast (Slide 31)

Este roteiro organiza a gravação do vídeo conforme orientado no Slide 31 (*"Faça o vídeo e vá pausando.. Colocando comentários em cada etapa"*).

---

## Preparação Antes de Iniciar a Gravação

1. Abra o **Windows Terminal** no Ubuntu (WSL2) e vá para a pasta do projeto:
   ```bash
   cd /mnt/c/dev/projects/college/atividade03_redes
   ```
2. Suba o ambiente isolado:
   ```bash
   sudo ./scripts/lab-up.sh
   ```
3. Divida o Windows Terminal em **3 painéis lado a lado** (ou 3 abas bem visíveis) e entre em cada namespace:
   - **Painel 1 (Verde — Host):** `sudo ./scripts/enter.sh host`
   - **Painel 2 (Amarelo — Node 2):** `sudo ./scripts/enter.sh node2`
   - **Painel 3 (Vermelho — Target):** `sudo ./scripts/enter.sh target`
4. Aumente a fonte do terminal (`Ctrl` + `+`) para que comandos e saídas fiquem nítidos no vídeo.

---

## Bloco 1 — Apresentação do Ambiente (≈ 45 segundos)

**O que mostrar na tela:**
- No terminal principal (ou em cada painel), execute:
  ```bash
  sudo ./scripts/lab-status.sh
  ```
- Mostre os 3 IPs (`192.168.100.122`, `.123`, `.124`), os 3 MACs distintos e a bridge `br-dcc042` (`192.168.100.1`).

**Comentário / Pausa sugerida:**
> "Neste laboratório da disciplina DCC042, montamos uma rede virtual isolada no WSL2 com Ubuntu usando Linux Network Namespaces (`ip netns`) conectados por uma bridge virtual. Temos 3 máquinas independentes: `host` (.122), `node2` (.123) e `target` (.124), cada uma com seu próprio IP, MAC, tabela ARP e pilha TCP/IP."

---

## Bloco 2 — Tarefa 1: Observação do Cache ARP (≈ 2 minutos)

### Cena 2.1 — Cache ARP inicial vazio
- **No painel `target`:** execute `arp -n` (mostra tabela vazia ou sem a entrada do `host`).
- **No painel `node2`:** execute o teste ARP da aula (conforme Slide 12, apontando para a interface `eth0`, MAC do `target` `02:42:ac:10:00:24` e IP do `target` `192.168.100.124`).
- **No painel `target`:** execute `arp -n` novamente.

**Comentário / Pausa sugerida:**
> "Notem que, mesmo enviando o pacote ARP de teste, a tabela ARP do `target` não foi alterada. Isso acontece porque o kernel Linux por padrão ignora respostas ARP não solicitadas quando ainda não existe uma entrada prévia para aquele IP no cache."

### Cena 2.2 — Populando o cache com `ping` e repetindo o teste
- **No painel `target`:** faça `ping -c 2 192.168.100.122` (ou para o gateway `192.168.100.1`) e rode `arp -n` para mostrar que a entrada apareceu com o MAC real (`02:42:ac:10:00:22`).
- **No painel `node2`:** repita o comando ARP do Slide 12 com o IP correspondente.
- **No painel `target`:** rode `arp -n` novamente e destaque a mudança do endereço MAC na tabela.

**Comentário / Pausa sugerida:**
> "Agora que o `target` já possuía uma entrada válida no cache ARP após o `ping`, a repetição do teste conseguiu sobrescrever o endereço MAC armazenado. Isso confirma a conclusão do Slide 15: o cache só é alterado quando a entrada já existe na tabela da máquina."

---

## Bloco 3 — Tarefa 2: Serviço Telnet, Fila TCP e `tcp_syncookies` (≈ 3 minutos)

### Cena 3.1 — Preparação do ambiente e explicação do `sysctl`
- Execute o script de preparação no modo didático:
  ```bash
  sudo ./scripts/setup-target-telnet.sh didatico
  ```
- **No painel `target`:** mostre `netstat -na` confirmando a porta `23` (Telnet) em estado `LISTEN`, e mostre os valores de `sysctl net.ipv4.tcp_syncookies net.ipv4.tcp_max_syn_backlog`.
- **No painel `host`:** faça um teste rápido com `telnet 192.168.100.124` (e saia com `Ctrl+]` + `quit`) para provar que o serviço está acessível normalmente antes do experimento.

**Comentário / Pausa sugerida:**
> "Iniciamos o serviço Telnet (`openbsd-inetd`) na porta 23 do `target` e ajustamos dois parâmetros do kernel: desabilitamos `tcp_syncookies` (que é a proteção nativa do Ubuntu contra esgotamento da fila SYN) e reduzimos `tcp_max_syn_backlog` de 1024 para 256 para tornar o esgotamento da fila TCP rapidamente observável."

### Cena 3.2 — Observação de pacotes (`tcpdump`) e fila `SYN_RECV` (`netstat`)
- **No painel `target`:** inicie uma captura filtrada para a porta 23:
  ```bash
  tcpdump -nn -i eth0 tcp port 23 -c 20
  ```
- **No painel `node2`:** execute o teste TCP da aula na porta 23 do `target` (conforme Slide 28).
- **No painel `target`:**
  1. Mostre na saída do `tcpdump` os segmentos `SYN` recebidos e as respostas `SYN-ACK` enviadas pelo servidor.
  2. Execute `netstat -na | grep SYN_RECV` (ou `netstat -na | grep -c SYN_RECV`) para evidenciar a fila de conexões semi-abertas preenchida.
- **No painel `host`:** tente conectar via `telnet 192.168.100.124` durante o teste e mostre a dificuldade/demora para estabelecer a conexão.

**Comentário / Pausa sugerida:**
> "No `tcpdump` vemos o servidor recebendo requisições `SYN` e respondendo com `SYN-ACK`, enquanto o `netstat -na` exibe a fila tomada por conexões no estado `SYN_RECV`. Como a fila está saturada e `tcp_syncookies` está desabilitado, a tentativa de conexão legítima via Telnet a partir do `host` fica prejudicada."

### Cena 3.3 — Comparação com a proteção ativa (`tcp_syncookies=1`) e encerramento
- Interrompa o teste no `node2` (`Ctrl+C`).
- Reative a proteção padrão do Ubuntu:
  ```bash
  sudo ./scripts/setup-target-telnet.sh protegido
  ```
- **Comentário final:** explique que com `tcp_syncookies=1` o Ubuntu mitiga o problema sem esgotar a fila de estado, e mencione brevemente que no Windows existe proteção equivalente (`SynAttackProtect`).
- Encerre o laboratório com:
  ```bash
  sudo ./scripts/lab-down.sh
  ```
