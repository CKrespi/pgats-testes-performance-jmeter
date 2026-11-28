# Testes de Performance com Apache JMeter

## Objetivo

Projeto acadêmico da disciplina de Automação de Testes de Performance da PGATS para validar a API de Pets com dois perfis de carga no Apache JMeter:

- modelo fechado com um número fixo de usuários virtuais;
- modelo aberto com chegadas controladas por taxa.

O plano também realiza login JWT antes das operações protegidas, cadastro e consulta de pets.

## Tecnologias

- Apache JMeter 5.6.3
- Java 21
- Node.js 20
- Express e API de Pets original
- PowerShell
- Git e GitHub

## Estrutura

```text
pgats-performance-jmeter/
├── api-de-pets/
├── tests/
│   └── performance-pets.jmx
├── config/
│   └── local.properties.example
├── scripts/
│   ├── setup.ps1
│   ├── start-api.ps1
│   └── run-tests.ps1
├── results/
└── README.md
```

`api-de-pets/` é ignorada pelo Git e deve ser clonada separadamente. Os arquivos em `results/` são locais e não são versionados por padrão.

## Pré-requisitos

- Git
- Node.js e npm
- Java 17 ou 21
- Apache JMeter 5.6.3

No Windows, o JMeter pode ser instalado com:

```powershell
winget install --id EclipseAdoptium.Temurin.17.JDK -e
winget install --id DEVCOM.JMeter -e
```

## Configuração

Execute a preparação:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\scripts\setup.ps1
```

Esse script clona a API original, executa `npm ci` e cria `config/local.properties` a partir do exemplo. As propriedades disponíveis incluem host, porta, usuário, senha, usuários do modelo fechado, ramp-up, iterações e taxa do modelo aberto.

## Inicialização da API

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\scripts\start-api.ps1
```

Ou manualmente:

```powershell
Set-Location api-de-pets
npm start
```

A API estará em `http://localhost:3000`, o Swagger em `http://localhost:3000/api-docs` e o status em `http://localhost:3000/status`.

A API mantém os dados em memória e reinicia sem os pets criados durante o teste.

## Contrato validado

- `POST /login`: usuário público `tiago`, senha `123456`, resposta HTTP 200 e campo `token`.
- `POST /pets`: requer `Authorization: Bearer <token>`, aceita `name` e `type`, resposta HTTP 201.
- `GET /pets`: requer o mesmo token, resposta HTTP 200 com array JSON.

Credenciais são valores públicos de demonstração disponibilizados pela API original.

## Modelo fechado

`Closed Model - Pets` usa o Thread Group tradicional:

- usuários virtuais: 5;
- ramp-up: 5 segundos;
- iterações por usuário: 5;
- think time: 500 a 1000 ms.

No modelo fechado, um novo ciclo só começa após a conclusão da jornada anterior. O login ocorre uma vez por thread virtual e o token é mantido na variável da thread. Os nomes dos pets são gerados dinamicamente com UUID em tempo de execução.

## Modelo aberto

`Open Model - Pets` usa o componente nativo Open Model Thread Group:

- ramp-up: 5 segundos;
- patamar: 20 segundos;
- ramp-down: 5 segundos;
- chegada no patamar: 2 jornadas por segundo.

Schedule efetivamente configurado:

```text
rate(0/sec) random_arrivals(5 sec) rate(2/sec) random_arrivals(20 sec) rate(2/sec) random_arrivals(5 sec) rate(0/sec)
```

Nesse modelo, o controle principal é a taxa de chegadas, não o número de usuários simultâneos. Cada chegada executa login, cadastro e consulta. A taxa de jornadas não representa diretamente requisições HTTP por segundo.

## Execução pela interface gráfica

1. Abra o JMeter.
2. Carregue `tests/performance-pets.jmx`.
3. Confirme que a API está disponível.
4. Use o seletor de propriedades `closed_enabled` e `open_enabled` conforme o cenário.
5. Execute em modo gráfico apenas para desenvolvimento e depuração.

## Execução pelo terminal

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\scripts\run-tests.ps1 -Model smoke
.\scripts\run-tests.ps1 -Model closed
.\scripts\run-tests.ps1 -Model open
.\scripts\run-tests.ps1 -Model both
```

Os resultados são gravados em pastas novas dentro de `results/`, com JTL e relatório HTML.

Comando JMeter equivalente:

```powershell
jmeter -n -t tests/performance-pets.jmx -l results/result.jtl -e -o results/html-report
```

## Validações

- login: HTTP 200 e token não vazio;
- cadastro: HTTP 201 e estrutura JSON;
- consulta: HTTP 200 e resposta JSON;
- autenticação dinâmica por variável de thread/jornada.

Os testes efetivos não usam View Results Tree e os assertions são avaliados no JTL.

## Resultados efetivamente obtidos

Ambientes executados em Windows contra a API local em `http://localhost:3000`.

### Smoke test

- fluxo fechado com 1 usuário e 1 iteração;
- POST /login, POST /pets e GET /pets;
- resultado: 3 requisições, 0 erros.

### Modelo fechado

- 5 usuários, ramp-up de 5 segundos e 5 iterações;
- 55 requisições;
- 0 erros;
- POST /login: 5 requisições, média 21 ms;
- POST /pets: 25 requisições, média 2,08 ms;
- GET /pets: 25 requisições, média 1,84 ms.

### Modelo aberto

- 30 segundos, chegando a 2 jornadas por segundo no patamar;
- 149 requisições;
- 0 erros;
- POST /login: 50 requisições, média 18,82 ms;
- POST /pets: 50 requisições, média 2,12 ms;
- GET /pets: 49 requisições, média 1,88 ms.

Os percentis calculados devem ser consultados no relatório HTML gerado pelo JMeter. Como os testes foram realizados localmente, não representam necessariamente o desempenho de produção.

## Referências

- API original: https://github.com/tiagotaq/api-de-pets
- JMeter Component Reference: https://jmeter.apache.org/usermanual/component_reference.html
- JMeter Getting Started: https://jmeter.apache.org/usermanual/get-started.html
