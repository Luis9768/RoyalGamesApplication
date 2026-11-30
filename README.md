# RoyalGamesApplication

Plataforma de e-commerce e catálogo de jogos eletrônicos construída com arquitetura fullstack moderna: backend em **C# .NET 8 Web API**, banco de dados relacional **SQL Server (SSMS)** e frontend em **React / Next.js (TypeScript)**, com suporte tanto para execução local direta (via SSMS) quanto via **Docker Compose**.

---

## 🚀 Tecnologias

- **Backend**: C# .NET 8, ASP.NET Core Web API, Entity Framework Core 8, Microsoft SQL Server, JWT Authentication, Swagger/OpenAPI.
- **Frontend**: Next.js 16 (Pages Router + API Proxy integrado), React 19, TypeScript, Axios, React-Toastify, Material UI (Paginação), CSS Modules (estilização Cyberpunk).
- **Banco de Dados**: Microsoft SQL Server / SSMS (com triggers de exclusão lógica e log de alterações, além de auto-seed na inicialização).
- **DevOps**: Docker e Docker Compose.

---

## 📁 Estrutura do Projeto

```text
RoyalGamesApplication/
├── backend/                       # API C# .NET 8
│   ├── Aplications/               # DTOs, Services, Regras de Negócio e DbInitializer
│   ├── Contexts/                  # DbContext do Entity Framework Core (SQL Server)
│   ├── Controllers/               # Endpoints REST (Jogos, Usuários, Gêneros, etc.)
│   ├── Domains/                   # Modelos e Entidades de Domínio
│   ├── Dockerfile                 # Multi-stage build .NET 8
│   └── Program.cs                 # Configuração de serviços, CORS, JWT e Swagger
├── frontend/                      # Aplicação Web Next.js / React
│   ├── public/                    # Assets públicos (imagens dos jogos, logos, banners)
│   ├── src/
│   │   ├── components/            # Header, Footer, Card, Lista de Jogos, Paginação
│   │   ├── pages/                 # Rotas: /home, /catalogo, /detalhe-produto/[id], /cadastro-jogo, /login, /api/[...path]
│   │   ├── services/              # Integração Axios tipada (API, Auth, Jogos, Plataformas)
│   │   └── utils/                 # Utilitários de autenticação, formatação e notificações
│   └── Dockerfile                 # Multi-stage build Next.js (Node 20 Alpine)
├── SQL/
│   └── RoyalGamesSQL.sql          # Script completo DDL/DML + Triggers para SSMS (SQL Server)
├── docker-compose.yml             # Orquestração completa (SQL Server + Backend + Frontend)
└── README.md
```

---

## 🔑 Credenciais Padrão (Seed Inicial)

Tanto o script `SQL/RoyalGamesSQL.sql` quanto o `DbInitializer` da API criam automaticamente o usuário administrador padrão:

- **Email do Administrador**: `carlos@vhburguer.com`
- **Senha**: `admin@123`

---

## 🛠️ Opção 1: Executar Localmente com SSMS (SQL Server Management Studio)

### 1. Banco de Dados (SSMS)
1. Abra o **SQL Server Management Studio (SSMS)** e conecte-se à sua instância (ex: `localhost`, `.\SQLEXPRESS` ou `(localdb)\MSSQLLocalDB`).
2. Abra o arquivo `SQL/RoyalGamesSQL.sql` e execute (**F5**).
   - Ele criará o banco `Royal_Gamess`, todas as tabelas, as triggers (`trg_excluirJogo`, `trg_ExclusaoUsuario`, `trg_AlteracaoJogo`) e os dados iniciais.
3. No arquivo `backend/appsettings.json`, ajuste `ConnectionStrings.Default` caso sua instância não seja `localhost` (por exemplo: `Server=.\\SQLEXPRESS;Database=Royal_Gamess;Trusted_Connection=True;TrustServerCertificate=True;` ou `Server=(localdb)\\MSSQLLocalDB;...`).

### 2. Backend (.NET 8)
```bash
cd backend
dotnet run
```
- A API subirá em `http://localhost:5000` (e `http://localhost:5270`).
- Swagger: [http://localhost:5000/swagger](http://localhost:5000/swagger)
- Health Check: [http://localhost:5000/health](http://localhost:5000/health)

### 3. Frontend (Next.js)
Em outro terminal:
```bash
cd frontend
npm install
npm run dev
```
- O frontend subirá em [http://localhost:3000](http://localhost:3000) e encaminhará automaticamente todas as chamadas `/api/*` para o backend via proxy integrado (`src/pages/api/[...path].ts`).

---

## ⚡ Opção 2: Executar com Docker Compose (SQL Server + Backend + Frontend)

Com o [Docker Desktop](https://www.docker.com/) instalado e aberto:

```bash
docker compose up -d --build
```

Acesse os serviços:
- **Frontend**: [http://localhost:3000](http://localhost:3000)
- **Backend (Swagger)**: [http://localhost:5000/swagger](http://localhost:5000/swagger)
- **Health Check da API**: [http://localhost:5000/health](http://localhost:5000/health)
- **SQL Server**: `localhost,1433` (Usuário: `sa`, Senha: `RoyalGames@2026!`, Banco: `Royal_Gamess` — pode conectar pelo SSMS usando esses dados)

> Caso a porta `1433` já esteja em uso na sua máquina pelo SQL Server local, execute com `SQLSERVER_PORT=1434 docker compose up -d --build`.

---

## 🌐 Testando com Cloudflare Tunnel

Como o frontend possui proxy reverso integrado em `/api/*`, basta expor a porta `3000` com **um único túnel**:

```bash
cloudflared tunnel --url http://localhost:3000
```

A URL `https://....trycloudflare.com` gerada funcionará para toda a aplicação (login, catálogo, imagens, cadastro, edição e inativação de jogos).
