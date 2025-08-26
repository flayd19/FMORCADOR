# 📋 Instruções de Configuração do Supabase

## 🚀 Configuração Inicial

### 1. Criar Projeto no Supabase

1. Acesse [https://app.supabase.com](https://app.supabase.com)
2. Faça login ou crie uma conta gratuita
3. Clique em "New Project"
4. Escolha sua organização
5. Preencha os dados do projeto:
   - **Name**: FM Orçamentos
   - **Database Password**: Crie uma senha forte
   - **Region**: Escolha a região mais próxima (ex: South America)
6. Clique em "Create new project"
7. Aguarde a criação do projeto (pode levar alguns minutos)

### 2. Obter Credenciais

1. No painel do projeto, vá para **Settings > API**
2. Copie as seguintes informações:
   - **Project URL**: `https://seu-projeto-id.supabase.co`
   - **anon public**: Chave pública (segura para frontend)
   - **service_role**: Chave de serviço (SECRETA - apenas backend)

### 3. Configurar Variáveis de Ambiente

#### Para Desenvolvimento Local:
1. Copie o arquivo `.env.example` para `.env`
2. Preencha com suas credenciais:
```env
SUPABASE_URL=https://seu-projeto-id.supabase.co
SUPABASE_ANON_KEY=sua-chave-publica-aqui
NODE_ENV=development
```

#### Para Deploy no Netlify:
1. Vá para **Site settings > Environment variables**
2. Adicione as variáveis:
   - `SUPABASE_URL`: URL do projeto
   - `SUPABASE_ANON_KEY`: Chave pública
   - `NODE_ENV`: production

## 🗄️ Configuração do Banco de Dados

### Executar Scripts SQL (ORDEM IMPORTANTE)

1. **Primeiro**: Execute `reset_schema.sql`
   - Cria todas as tabelas
   - Define relacionamentos
   - Insere dados iniciais

2. **Segundo**: Execute `rls_policies.sql`
   - Configura segurança Row Level Security
   - Define políticas de acesso
   - Cria funções de segurança

3. **Terceiro**: Execute `advanced_functions.sql`
   - Adiciona funções de relatórios
   - Cria funções de cálculo
   - Implementa análises avançadas

### Como Executar os Scripts:

1. No painel Supabase, vá para **SQL Editor**
2. Clique em "New query"
3. Copie e cole o conteúdo do primeiro script
4. Clique em "Run" ou pressione `Ctrl+Enter`
5. Repita para os outros scripts **na ordem correta**

## 🔐 Configuração de Autenticação

### Habilitar Provedores de Login

1. Vá para **Authentication > Providers**
2. Configure os provedores desejados:
   - **Email**: Já habilitado por padrão
   - **Google**: Configure OAuth (opcional)
   - **GitHub**: Configure OAuth (opcional)

### Configurar URLs de Redirecionamento

1. Em **Authentication > URL Configuration**
2. Adicione suas URLs:
   - **Site URL**: `http://localhost:8000` (desenvolvimento)
   - **Site URL**: `https://seu-site.netlify.app` (produção)
   - **Redirect URLs**: Adicione ambas as URLs acima

## 📊 Estrutura do Banco de Dados

### Tabelas Principais

- **materials**: Materiais (chapas de zinco)
- **custom_prices**: Preços personalizados por usuário
- **budgets**: Orçamentos
- **budget_items**: Itens dos orçamentos
- **budget_history**: Histórico de mudanças

### Views

- **materials_with_custom_prices**: Materiais com preços efetivos
- **budget_details**: Orçamentos com informações consolidadas

### Funções Principais

- `get_dashboard_data()`: Dados do dashboard
- `get_monthly_sales_report()`: Relatório mensal
- `get_budget_profit_details()`: Detalhes de lucro
- `calculate_budget_totals()`: Recalcular totais

## 🔒 Segurança (RLS)

### Políticas Implementadas

- **Materiais**: Leitura pública, modificação apenas admins
- **Preços Personalizados**: Isolamento por usuário
- **Orçamentos**: Isolamento por usuário
- **Itens**: Acesso baseado no dono do orçamento
- **Histórico**: Acesso baseado no dono do orçamento

### Verificar Segurança

1. Teste com diferentes usuários
2. Verifique se cada usuário vê apenas seus dados
3. Confirme que materiais são visíveis para todos

## 🧪 Testes

### Testar Conexão

```javascript
// No console do navegador
import { supabase } from './supabase/config.js';

// Testar conexão
const { data, error } = await supabase.from('materials').select('count');
console.log('Conexão:', error ? 'Falhou' : 'Sucesso');
```

### Testar Autenticação

```javascript
// Registrar usuário teste
const { data, error } = await supabase.auth.signUp({
  email: 'teste@exemplo.com',
  password: 'senha123'
});
```

### Testar Dados

```javascript
// Buscar materiais
const { data } = await supabase.from('materials').select('*');
console.log('Materiais:', data);
```

## 🚨 Solução de Problemas

### Erro: "relation does not exist"
- Execute os scripts SQL na ordem correta
- Verifique se o script foi executado completamente

### Erro: "JWT expired" ou "Invalid JWT"
- Verifique se as chaves estão corretas
- Confirme se a URL do projeto está certa

### Erro: "Row Level Security"
- Verifique se o usuário está autenticado
- Confirme se as políticas RLS foram aplicadas

### Erro: "Permission denied"
- Verifique as políticas de segurança
- Confirme se o usuário tem permissão para a operação

## 📈 Monitoramento

### Métricas Importantes

1. **Database > Reports**: Uso do banco
2. **Authentication > Users**: Usuários registrados
3. **API > Logs**: Logs de requisições
4. **Settings > Usage**: Uso geral do projeto

### Limites do Plano Gratuito

- **Database**: 500MB
- **Auth users**: 50,000
- **API requests**: 500,000/mês
- **Storage**: 1GB
- **Bandwidth**: 5GB

## 🔄 Backup e Manutenção

### Backup Automático
- Supabase faz backup automático
- Retenção de 7 dias no plano gratuito

### Backup Manual
```sql
-- Exportar dados do usuário
SELECT export_user_data();
```

### Limpeza Periódica
```sql
-- Limpar histórico antigo (opcional)
DELETE FROM budget_history 
WHERE created_at < NOW() - INTERVAL '1 year';
```

## 📞 Suporte

### Recursos Úteis

- [Documentação Supabase](https://supabase.com/docs)
- [Comunidade Discord](https://discord.supabase.com)
- [GitHub Issues](https://github.com/supabase/supabase/issues)

### Contato do Projeto

- **Desenvolvedor**: FM Orçamentos Team
- **Email**: suporte@fmorcamentos.com
- **GitHub**: [Link do repositório]

---

## ✅ Checklist de Configuração

- [ ] Projeto Supabase criado
- [ ] Credenciais copiadas
- [ ] Variáveis de ambiente configuradas
- [ ] Script `reset_schema.sql` executado
- [ ] Script `rls_policies.sql` executado
- [ ] Script `advanced_functions.sql` executado
- [ ] Autenticação configurada
- [ ] URLs de redirecionamento definidas
- [ ] Testes de conexão realizados
- [ ] Testes de autenticação realizados
- [ ] Testes de dados realizados
- [ ] Deploy no Netlify configurado
- [ ] Monitoramento configurado

**🎉 Parabéns! Seu Supabase está configurado e pronto para uso!**