# 🏗️ FM Orçamentos - Sistema de Orçamentos

> Sistema web completo para criação e gestão de orçamentos com cálculo automático de lucro

[![Netlify Status](https://api.netlify.com/api/v1/badges/your-site-id/deploy-status)](https://app.netlify.com/sites/fm-orcamentos/deploys)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Version](https://img.shields.io/badge/version-1.0.0-blue.svg)](https://github.com/seu-usuario/fm-orcamentos)

## 📋 Índice

- [Sobre o Projeto](#-sobre-o-projeto)
- [Funcionalidades](#-funcionalidades)
- [Tecnologias](#-tecnologias)
- [Deploy no Netlify](#-deploy-no-netlify)
- [Configuração Local](#-configuração-local)
- [Estrutura do Projeto](#-estrutura-do-projeto)
- [Backend Supabase](#-backend-supabase)
- [Scripts Disponíveis](#-scripts-disponíveis)
- [Contribuição](#-contribuição)
- [Licença](#-licença)

## 🎯 Sobre o Projeto

O **FM Orçamentos** é uma aplicação web moderna para criação e gestão de orçamentos de materiais de construção. O sistema permite:

- ✅ Criação de orçamentos detalhados
- ✅ Gestão de tabelas de preços (padrão e personalizada)
- ✅ Cálculo automático de lucro
- ✅ Interface intuitiva e responsiva
- ✅ Armazenamento local e em nuvem (Supabase)
- ✅ Deploy otimizado para Netlify

## 🚀 Funcionalidades

### 📊 Gestão de Orçamentos
- Criação de orçamentos com dados do cliente
- Adição de itens com quantidades e preços
- Cálculo automático de totais
- Visualização de lucro por item e total
- Histórico de orçamentos salvos

### 💰 Cálculo de Lucro
- Comparação entre preços padrão e personalizados
- Exibição visual de lucro/prejuízo
- Percentual de margem de lucro
- Resumo financeiro detalhado

### 📋 Gestão de Tabelas
- Tabela de materiais padrão
- Tabela de preços personalizados
- Edição inline de preços
- Categorização de materiais

### 🎨 Interface
- Design moderno e responsivo
- Animações suaves
- Feedback visual em tempo real
- Experiência otimizada para mobile

## 🛠️ Tecnologias

### Frontend
- **HTML5** - Estrutura semântica
- **CSS3** - Estilização moderna com Grid/Flexbox
- **JavaScript ES6+** - Lógica da aplicação
- **LocalStorage** - Armazenamento local

### Backend
- **Supabase** - Backend as a Service
- **PostgreSQL** - Banco de dados
- **Row Level Security** - Segurança de dados

### Deploy
- **Netlify** - Hospedagem e CI/CD
- **Git** - Controle de versão

## 🌐 Deploy no Netlify

### Método 1: Deploy Automático (Recomendado)

1. **Fork do Repositório**
   ```bash
   # Clone o repositório
   git clone https://github.com/seu-usuario/fm-orcamentos.git
   cd fm-orcamentos
   ```

2. **Conectar ao Netlify**
   - Acesse [netlify.com](https://netlify.com)
   - Clique em "New site from Git"
   - Conecte sua conta GitHub
   - Selecione o repositório `fm-orcamentos`

3. **Configurar Build**
   - **Build command**: `npm run build`
   - **Publish directory**: `.`
   - **Node version**: `18`

4. **Configurar Variáveis de Ambiente**
   - Vá em Site settings > Environment variables
   - Adicione as variáveis do arquivo `.env.example`:
   ```
   SUPABASE_URL=https://your-project.supabase.co
   SUPABASE_ANON_KEY=your-anon-key
   NODE_ENV=production
   ```

5. **Deploy**
   - Clique em "Deploy site"
   - Aguarde o build completar
   - Acesse sua URL do Netlify

### Método 2: Deploy Manual

1. **Preparar Arquivos**
   ```bash
   npm install
   npm run build
   ```

2. **Deploy via Netlify CLI**
   ```bash
   # Instalar Netlify CLI
   npm install -g netlify-cli
   
   # Login no Netlify
   netlify login
   
   # Deploy
   netlify deploy --prod
   ```

3. **Deploy via Interface Web**
   - Acesse [netlify.com/drop](https://netlify.com/drop)
   - Arraste a pasta do projeto
   - Configure domínio personalizado (opcional)

### Método 3: Deploy com GitHub Actions

1. **Criar Workflow**
   ```yaml
   # .github/workflows/deploy.yml
   name: Deploy to Netlify
   on:
     push:
       branches: [ main ]
   jobs:
     deploy:
       runs-on: ubuntu-latest
       steps:
         - uses: actions/checkout@v3
         - uses: actions/setup-node@v3
           with:
             node-version: '18'
         - run: npm install
         - run: npm run build
         - uses: netlify/actions/cli@master
           with:
             args: deploy --prod
           env:
             NETLIFY_AUTH_TOKEN: ${{ secrets.NETLIFY_AUTH_TOKEN }}
             NETLIFY_SITE_ID: ${{ secrets.NETLIFY_SITE_ID }}
   ```

## 💻 Configuração Local

### Pré-requisitos
- Node.js 16+ 
- npm 8+
- Git

### Instalação

1. **Clone o repositório**
   ```bash
   git clone https://github.com/seu-usuario/fm-orcamentos.git
   cd fm-orcamentos
   ```

2. **Instale dependências**
   ```bash
   npm install
   ```

3. **Configure variáveis de ambiente**
   ```bash
   cp .env.example .env
   # Edite o arquivo .env com suas credenciais
   ```

4. **Inicie o servidor local**
   ```bash
   npm run dev
   ```

5. **Acesse a aplicação**
   - Abra http://localhost:8000

## 📁 Estrutura do Projeto

```
fm-orcamentos/
├── 📄 index.html              # Página principal
├── 🎨 styles.css              # Estilos CSS
├── ⚡ script.js               # Lógica JavaScript
├── 🖼️ logo.svg                # Logo da aplicação
├── 🖼️ logo.aços.fm.jpeg       # Logo alternativo
├── 📋 package.json            # Dependências e scripts
├── 🌐 netlify.toml            # Configuração Netlify
├── 🔀 _redirects              # Redirects SPA
├── 🔒 _headers                # Headers de segurança
├── 🔐 .env.example            # Template de variáveis
├── 🚫 .gitignore              # Arquivos ignorados
├── 📖 README.md               # Este arquivo
└── 📂 supabase/               # Backend Supabase
    ├── 🗄️ schema.sql           # Estrutura do banco
    ├── 🔒 security.sql         # Políticas RLS
    ├── ⚙️ functions.sql        # Funções SQL
    ├── 🔧 config.js            # Cliente Supabase
    └── 📖 README.md            # Docs do backend
```

## 🗄️ Backend Supabase

### Configuração

1. **Criar Projeto Supabase**
   - Acesse [supabase.com](https://supabase.com)
   - Crie um novo projeto
   - Anote URL e chaves de API

2. **Executar Scripts SQL**
   ```sql
   -- 1. Executar schema.sql (estrutura)
   -- 2. Executar security.sql (segurança)
   -- 3. Executar functions.sql (funções)
   ```

3. **Configurar Variáveis**
   ```env
   SUPABASE_URL=https://your-project.supabase.co
   SUPABASE_ANON_KEY=your-anon-key
   ```

### Estrutura do Banco

- **materials** - Materiais padrão
- **custom_prices** - Preços personalizados
- **budgets** - Orçamentos principais
- **budget_items** - Itens dos orçamentos
- **budget_history** - Histórico de mudanças

## 📜 Scripts Disponíveis

```bash
# Desenvolvimento
npm run dev          # Servidor local com hot reload
npm start            # Servidor local simples

# Build e Deploy
npm run build        # Build para produção
npm run preview      # Preview do build
npm run deploy       # Deploy para Netlify

# Qualidade de Código
npm run lint         # Verificar código
npm run lint:fix     # Corrigir problemas
npm run format       # Formatar código
npm test             # Executar testes

# Utilitários
npm run clean        # Limpar arquivos build
npm run backup       # Backup do projeto
npm run setup        # Configuração inicial
```

## 🔧 Configurações Avançadas

### Domínio Personalizado

1. **No Netlify Dashboard**
   - Site settings > Domain management
   - Add custom domain
   - Configure DNS records

2. **Configurar HTTPS**
   - Automatic HTTPS via Let's Encrypt
   - Force HTTPS redirect

### Otimizações de Performance

1. **Compressão**
   - Gzip automático no Netlify
   - Minificação de assets

2. **Cache**
   - Headers de cache otimizados
   - CDN global do Netlify

3. **SEO**
   - Meta tags otimizadas
   - Sitemap automático
   - Robots.txt configurado

### Monitoramento

1. **Analytics**
   - Netlify Analytics
   - Google Analytics (opcional)

2. **Performance**
   - Lighthouse CI
   - Core Web Vitals

3. **Uptime**
   - Netlify Status
   - Alertas de deploy

## 🔒 Segurança

### Headers de Segurança
- Content Security Policy (CSP)
- X-Frame-Options
- X-XSS-Protection
- Strict-Transport-Security

### Proteção de Dados
- Row Level Security (RLS)
- Variáveis de ambiente seguras
- HTTPS obrigatório

### Backup
- Backup automático do Supabase
- Versionamento no Git
- Scripts de backup local

## 🐛 Troubleshooting

### Problemas Comuns

1. **Build falha no Netlify**
   ```bash
   # Verificar logs no dashboard
   # Testar build local
   npm run build
   ```

2. **404 em rotas**
   ```bash
   # Verificar _redirects
   # Confirmar SPA fallback
   ```

3. **Erro de CORS**
   ```bash
   # Verificar headers
   # Configurar Supabase CORS
   ```

4. **Variáveis de ambiente**
   ```bash
   # Verificar no Netlify dashboard
   # Confirmar nomes das variáveis
   ```

### Debug Local

```bash
# Verificar configuração
npm run test

# Simular build do Netlify
netlify dev

# Verificar headers
curl -I https://seu-site.netlify.app
```

## 🤝 Contribuição

1. **Fork o projeto**
2. **Crie uma branch** (`git checkout -b feature/nova-funcionalidade`)
3. **Commit suas mudanças** (`git commit -m 'Adiciona nova funcionalidade'`)
4. **Push para a branch** (`git push origin feature/nova-funcionalidade`)
5. **Abra um Pull Request**

### Padrões de Código

- Use ESLint e Prettier
- Siga convenções de commit
- Adicione testes quando necessário
- Documente mudanças importantes

## 📄 Licença

Este projeto está sob a licença MIT. Veja o arquivo [LICENSE](LICENSE) para detalhes.

## 👥 Equipe

- **Desenvolvedor Principal** - [Seu Nome](https://github.com/seu-usuario)
- **Designer** - [Nome do Designer](https://github.com/designer)

## 🙏 Agradecimentos

- [Netlify](https://netlify.com) - Hospedagem e CI/CD
- [Supabase](https://supabase.com) - Backend as a Service
- [Comunidade Open Source](https://github.com) - Inspiração e ferramentas

## 📞 Suporte

- **Email**: contato@fmorcamentos.com
- **Issues**: [GitHub Issues](https://github.com/seu-usuario/fm-orcamentos/issues)
- **Documentação**: [Wiki do Projeto](https://github.com/seu-usuario/fm-orcamentos/wiki)

---

<div align="center">
  <p>Feito com ❤️ para a comunidade</p>
  <p>⭐ Deixe uma estrela se este projeto te ajudou!</p>
</div>