# Relatório Técnico — Laboratório TCP/IP (DCC042 — UFJF)

**Disciplina:** Redes de Computadores (DCC042)  
**Instituição:** Universidade Federal de Juiz de Fora (UFJF)  
**Professor:** Alex Borges Vieira  

---

## 1. Introdução

O conjunto de protocolos TCP/IP foi originalmente projetado com foco em interoperabilidade, robustez contra falhas físicas e eficiência na entrega de pacotes, partindo da premissa de que os nós participantes da rede eram cooperativos. Como destacado em aula, mecanismos de segurança adicionados *a posteriori* enfrentam limitações estruturais herdadas dessas decisões iniciais de projeto.

Este relatório analisa dois estudos clássicos de comportamento de protocolos em ambiente isolado (WSL2 Ubuntu com `ip netns`):

1. **Camada de Enlace / Rede (ARP):** funcionamento e atualização dinâmica do cache ARP.
2. **Camada de Transporte (TCP):** estabelecimento de conexões via *3-way handshake*, gerenciamento da fila de conexões semi-abertas (`SYN_RECV`) e mecanismos de proteção no Linux e no Windows.

---

## 2. Tarefa 1 — Comportamento do Cache ARP

### 2.1 Como o protocolo ARP funciona
O *Address Resolution Protocol* (ARP — RFC 826) traduz endereços lógicos da camada de rede (IPv4) em endereços físicos da camada de enlace (MAC) dentro de um mesmo domínio de broadcast (LAN). Para evitar consultas repetitivas a cada pacote enviado, o sistema operacional mantém uma **tabela de cache ARP** em memória (`arp -n`), associando temporariamente cada IP ao respectivo MAC.

Como o ARP é um protocolo **sem estado (*stateless*) e sem autenticação nativa**, os hosts historicamente confiam nas respostas recebidas na LAN para atualizar suas entradas de cache.

### 2.2 Observação experimental (por que a entrada prévia no cache importa)
Durante o experimento em Linux moderno (Ubuntu), observa-se um comportamento importante:

1. **Antes de existir comunicação prévia:** quando o `target` ainda não possui uma entrada no cache ARP para determinado IP (ex.: o Gateway `192.168.100.1` ou o `host` `192.168.100.122`), pacotes ARP *reply* não solicitados geralmente **não criam** uma nova entrada na tabela ARP do kernel Linux (comportamento controlado por `net.ipv4.conf.*.arp_accept`, cujo valor padrão é `0`).
2. **Após a população do cache (`ping`):** quando o `target` envia um `ping` para o `host` (ou para o Gateway), ocorre uma resolução ARP legítima e o kernel cria a entrada correspondente no cache.
3. **Atualização de entrada existente:** uma vez que a entrada já existe na tabela ARP do `target`, o kernel passa a aceitar atualizações para aquele IP, substituindo o endereço MAC armazenado.

**Conclusão (alinhada ao Slide 15):** em sistemas Linux com configuração padrão, a alteração do cache ARP só produz efeito prático quando o destinatário já mantém uma entrada ativa para o IP correspondente em sua tabela ARP.

### 2.3 Medidas de Mitigação
- **Entradas ARP estáticas (`arp -s` / `ip neigh replace ... nud permanent`):** úteis em ambientes pequenos ou para proteger o endereço MAC do gateway padrão.
- **Dynamic ARP Inspection (DAI):** recurso de switches gerenciáveis que valida pacotes ARP comparando-os com a tabela confiável do *DHCP Snooping*.
- **Segmentação de rede e criptografia nas camadas superiores (TLS/SSH):** reduz o impacto de desvios de tráfego na LAN.

---

## 3. Tarefa 2 — Fila de Conexões TCP e Proteções contra Inundação de SYN

### 3.1 O TCP *3-Way Handshake* e o estado `SYN_RECV`
Para estabelecer uma conexão confiável, o TCP utiliza o *3-way handshake*:

1. **Cliente → Servidor:** envia segmento com a flag `SYN`.
2. **Servidor → Cliente:** aloca recursos de estado na fila de conexões semi-abertas (*SYN queue*), muda o estado para `SYN_RECV` e responde com `SYN-ACK`.
3. **Cliente → Servidor:** responde com `ACK`, concluindo o aperto de mão e movendo a conexão para o estado `ESTABLISHED`.

Se um grande volume de segmentos `SYN` chegar sem que o terceiro passo (`ACK`) seja concluído, o servidor mantém diversas entradas pendentes em `SYN_RECV` aguardando *timeout* e retransmissões de `SYN-ACK`. Caso a fila se esgote, novas conexões legítimas (como um cliente `telnet` partindo do `host`) podem sofrer atrasos severos ou ser recusadas.

### 3.2 Resposta à pergunta do Slide 26: "Por que?"
Nos slides da disciplina, antes de observar o comportamento da fila TCP no servidor Ubuntu, ajustam-se dois parâmetros via `sysctl`:

```bash
sysctl -w net.ipv4.tcp_syncookies=0
sysctl -w net.ipv4.tcp_max_syn_backlog=256
```

**Por que esses dois ajustes são necessários no experimento?**

1. **Desabilitar `net.ipv4.tcp_syncookies` (`= 0`):**
   - Por padrão, o kernel Linux no Ubuntu vem com **SYN Cookies habilitados** (`1`).
   - Quando a fila SYN começa a encher, o mecanismo de *SYN Cookies* evita alocar memória para conexões semi-abertas: em vez disso, o servidor codifica os parâmetros essenciais da conexão dentro do *Initial Sequence Number* (ISN) enviado no `SYN-ACK` (usando uma função criptográfica). O estado completo da conexão só é alocado se o cliente retornar o `ACK` válido.
   - Portanto, com `tcp_syncookies=1`, o sistema resiste naturalmente à sobrecarga da fila e o fenômeno clássico de esgotamento de buffer não fica visível no laboratório. Desabilitá-lo permite demonstrar a vulnerabilidade histórica original do TCP.

2. **Reduzir `net.ipv4.tcp_max_syn_backlog` (de `1024` para `256`):**
   - *(Observação: o texto do slide menciona "aumentar de 1024 para 256", tratando-se claramente de uma **redução** do limite.)*
   - Esse parâmetro define quantas requisições de conexão semi-abertas (`SYN_RECV`) o kernel aceita manter simultaneamente na fila antes de descartar novos pedidos.
   - Reduzir o tamanho da fila para `256` diminui o buffer disponível, fazendo com que a saturação da fila TCP ocorra rapidamente e fique claramente observável em `netstat -na` e na tentativa de conexão `telnet` a partir do `host`.

### 3.3 Resposta à pergunta do Slide 30: "Será que o Windows tem?"
**Sim!** A pilha TCP/IP do Windows possui mecanismos próprios de proteção contra esgotamento da fila SYN, historicamente concentrados no recurso **`SynAttackProtect`** (e recursos modernos integrados à pilha TCP/IP do Windows Vista/7/10/11 e Windows Server):

- **Como funciona o `SynAttackProtect`:** quando o sistema detecta um número elevado de conexões semi-abertas em `SYN_RECEIVED`, ele entra automaticamente em modo de proteção, reduzindo o número de retransmissões de `SYN-ACK`, encurtando o tempo de retenção de entradas incompletas na fila e atrasando a alocação de recursos completos (*route cache* / estruturas completas de socket) até que o *3-way handshake* seja concluído.
- **Evolução nas versões modernas do Windows:** além do gerenciamento dinâmico de backlog (*Dynamic Backlog*), versões atuais do Windows Server e Windows 10/11 contam com proteção integrada na pilha TCP/IP e integração com o Windows Defender Firewall, reduzindo significativamente a suscetibilidade a esgotamento simples de fila SYN.

---

## 4. Conclusão Geral

O laboratório evidencia duas lições centrais de segurança em redes:

1. **Segurança deve ser planejada desde o projeto:** protocolos criados sem autenticação ou controle de estado (como ARP e o handshake TCP clássico) exigem camadas adicionais de defesa.
2. **Sistemas operacionais modernos evoluíram com mitigações nativas:** recursos como `arp_accept=0`, `tcp_syncookies` no Linux e `SynAttackProtect` no Windows mitigam na prática grande parte dos problemas clássicos demonstrados em sala, mas compreender seu funcionamento interno continua essencial para configurar, diagnosticar e proteger infraestruturas de rede.
