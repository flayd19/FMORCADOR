# 🚀 Configuração do Backend Supabase

Este diretório contém toda a estrutura de backend para o sistema de orçamentos usando Supabase.

## 📁 Estrutura de Arquivos

```
supabase/
├── schema.sql          # Estrutura do banco de dados
├── security.sql        # Políticas de segurança RLS
├── functions.sql       # Funções SQL personalizadas
├── config.js          # Configuração e API do Supabase
└── README.md          # Este arquivo
```

## 🛠️ Configuração Inicial

### 1. Criar Projeto no Supabase

1. Acesse [Supabase](https://supabase.com)
2. Crie uma conta ou faça login
3. Clique em "New Project"
4. Escolha sua organização
5. Preencha os dados do projeto:
   - **Name**: FM Orçamentos
   - **Database Password**: Escolha uma senha forte
   - **Region**: Escolha a região mais próxima
6. Clique em "Create new project"

### 2. Obter Credenciais

1. No dashboard do projeto, vá em **Settings > API**
2. Copie as seguintes informações:
   - **Project URL**
   - **anon public key**
   - **service_role secret key** (mantenha em segredo!)

### 3. Configurar Variáveis de Ambiente

1. Copie o arquivo `.env.example` para `.env`:
   ```bash
   cp .env.example .env
   ```

2. Edite o arquivo `.env` com suas credenciais:
   ```env
   SUPABASE_URL=https://seu-projeto-id.supabase.co
   SUPABASE_ANON_KEY=sua-chave-anon-aqui
   SUPABASE_SERVICE_KEY=sua-chave-service-aqui
   ```

### 4. Executar Scripts SQL

Execute os scripts na seguinte ordem no **SQL Editor** do Supabase:

#### 4.1 Estrutura do Banco (schema.sql)
1. Vá em **SQL Editor** no dashboard
2. Clique em "New query"
3. Copie e cole o conteúdo de `schema.sql`
4. Clique em "Run" para executar

#### 4.2 Políticas de Segurança (security.sql)
1. Crie uma nova query
2. Copie e cole o conteúdo de `security.sql`
3. Execute o script

#### 4.3 Funções Personalizadas (functions.sql)
1. Crie uma nova query
2. Copie e cole o conteúdo de `functions.sql`
3. Execute o script

### 5. Verificar Instalação

1. Vá em **Table Editor** no dashboard
2. Verifique se as seguintes tabelas foram criadas:
   - `materials`
   - `custom_prices`
   - `budgets`
   - `budget_items`
   - `budget_history`

## 📊 Estrutura do Banco de Dados

### Tabelas Principais

#### `materials` - Materiais Padrão
- Armazena todos os materiais disponíveis
- Preços padrão da tabela original
- Categorização por tipo de material

#### `custom_prices` - Preços Personalizados
- Preços customizados por usuário
- Vinculados aos materiais da tabela padrão
- Permite sobrescrever preços padrão

#### `budgets` - Orçamentos
- Dados principais do orçamento
- Informações do cliente
- Totais e cálculos de lucro

#### `budget_items` - Itens do Orçamento
- Itens individuais de cada orçamento
- Quantidades e preços aplicados
- Cálculos de lucro por item

#### `budget_history` - Histórico
- Log de todas as alterações
- Auditoria completa do sistema

### Views Úteis

#### `materials_with_custom_prices`
- Materiais com preços personalizados do usuário
- Preço efetivo (personalizado ou padrão)

#### `budget_details`
- Orçamentos com contagem de itens
- Informações resumidas

## 🔒 Segurança (RLS)

O sistema implementa **Row Level Security** para garantir que:

- ✅ Usuários só acessam seus próprios dados
- ✅ Materiais padrão são visíveis para todos
- ✅ Preços personalizados são privados
- ✅ Orçamentos são isolados por usuário
- ✅ Histórico é protegido e auditável

## 🚀 Funções Disponíveis

### Cálculos de Lucro
- `get_effective_price()` - Preço efetivo de um material
- `calculate_budget_profit()` - Lucro total de um orçamento
- `get_profit_by_category()` - Lucro por categoria

### Relatórios
- `get_user_statistics()` - Estatísticas do usuário
- `get_top_profitable_materials()` - Materiais mais lucrativos

### Operações
- `duplicate_budget()` - Duplicar orçamento
- `finalize_budget()` - Finalizar orçamento

### Busca e Filtros
- `search_materials()` - Buscar materiais com filtros
- `search_budgets()` - Buscar orçamentos com filtros

## 📱 Integração com Frontend

### Instalação das Dependências

```bash
npm install @supabase/supabase-js
```

### Uso Básico

```javascript
import { supabase } from './supabase/config.js';

// Buscar materiais
const { data: materials } = await supabase
  .from('materials')
  .select('*')
  .eq('is_active', true);

// Criar orçamento
const { data: budget } = await supabase
  .from('budgets')
  .insert({
    title: 'Novo Orçamento',
    client_name: 'Cliente Teste'
  })
  .select()
  .single();
```

## 🔄 Atualizações Automáticas

O sistema inclui:

- **Triggers** para atualização de timestamps
- **Cálculos automáticos** de totais e lucros
- **Auditoria automática** de mudanças
- **Validações** de integridade

## 📈 Monitoramento

### Dashboard do Supabase
- **Database**: Visualizar tabelas e dados
- **Auth**: Gerenciar usuários
- **Storage**: Arquivos (se implementado)
- **Edge Functions**: Funções serverless
- **Logs**: Monitorar atividade

### Métricas Importantes
- Número de usuários ativos
- Orçamentos criados por período
- Performance das queries
- Uso de storage

## 🛡️ Backup e Recuperação

### Backup Automático
O Supabase faz backup automático, mas você pode:

1. **Exportar dados**:
   ```sql
   COPY (SELECT * FROM materials) TO STDOUT WITH CSV HEADER;
   ```

2. **Backup do schema**:
   ```bash
   pg_dump -h db.xxx.supabase.co -U postgres -d postgres --schema-only
   ```

## 🚨 Troubleshooting

### Problemas Comuns

#### Erro de Conexão
- Verifique as credenciais no `.env`
- Confirme se o projeto está ativo
- Teste a conectividade

#### RLS Bloqueando Acesso
- Verifique se o usuário está autenticado
- Confirme as políticas de segurança
- Teste com dados de exemplo

#### Funções SQL com Erro
- Verifique a sintaxe no SQL Editor
- Confirme se as dependências existem
- Teste com parâmetros simples

### Logs e Debug

```javascript
// Habilitar logs detalhados
const { data, error } = await supabase
  .from('materials')
  .select('*');

if (error) {
  console.error('Erro Supabase:', error);
}
```

## 📞 Suporte

- **Documentação**: [docs.supabase.com](https://docs.supabase.com)
- **Discord**: [discord.supabase.com](https://discord.supabase.com)
- **GitHub**: [github.com/supabase/supabase](https://github.com/supabase/supabase)

## 🎯 Próximos Passos

1. ✅ Configurar projeto Supabase
2. ✅ Executar scripts SQL
3. ✅ Configurar variáveis de ambiente
4. 🔄 Integrar com frontend existente
5. 🔄 Implementar autenticação
6. 🔄 Testar funcionalidades
7. 🔄 Deploy em produção

---

**Desenvolvido para FM Orçamentos** 🏗️💰