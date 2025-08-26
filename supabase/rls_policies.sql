-- =====================================================
-- POLÍTICAS DE SEGURANÇA RLS (ROW LEVEL SECURITY)
-- Execute após criar o esquema principal
-- =====================================================

-- Habilitar RLS em todas as tabelas
ALTER TABLE materials ENABLE ROW LEVEL SECURITY;
ALTER TABLE custom_prices ENABLE ROW LEVEL SECURITY;
ALTER TABLE budgets ENABLE ROW LEVEL SECURITY;
ALTER TABLE budget_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE budget_history ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- POLÍTICAS PARA TABELA MATERIALS
-- Materiais são públicos para leitura, apenas admins podem modificar
-- =====================================================

-- Política de leitura: todos os usuários autenticados podem ver materiais
CREATE POLICY "materials_select_policy" ON materials
    FOR SELECT
    TO authenticated
    USING (is_active = true);

-- Política de inserção: apenas usuários com role admin
CREATE POLICY "materials_insert_policy" ON materials
    FOR INSERT
    TO authenticated
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM auth.users 
            WHERE id = auth.uid() 
            AND raw_user_meta_data->>'role' = 'admin'
        )
    );

-- Política de atualização: apenas usuários com role admin
CREATE POLICY "materials_update_policy" ON materials
    FOR UPDATE
    TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM auth.users 
            WHERE id = auth.uid() 
            AND raw_user_meta_data->>'role' = 'admin'
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM auth.users 
            WHERE id = auth.uid() 
            AND raw_user_meta_data->>'role' = 'admin'
        )
    );

-- Política de exclusão: apenas usuários com role admin
CREATE POLICY "materials_delete_policy" ON materials
    FOR DELETE
    TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM auth.users 
            WHERE id = auth.uid() 
            AND raw_user_meta_data->>'role' = 'admin'
        )
    );

-- =====================================================
-- POLÍTICAS PARA TABELA CUSTOM_PRICES
-- Usuários só podem ver e modificar seus próprios preços personalizados
-- =====================================================

-- Política de leitura: usuário só vê seus próprios preços
CREATE POLICY "custom_prices_select_policy" ON custom_prices
    FOR SELECT
    TO authenticated
    USING (user_id = auth.uid());

-- Política de inserção: usuário só pode criar preços para si mesmo
CREATE POLICY "custom_prices_insert_policy" ON custom_prices
    FOR INSERT
    TO authenticated
    WITH CHECK (user_id = auth.uid());

-- Política de atualização: usuário só pode atualizar seus próprios preços
CREATE POLICY "custom_prices_update_policy" ON custom_prices
    FOR UPDATE
    TO authenticated
    USING (user_id = auth.uid())
    WITH CHECK (user_id = auth.uid());

-- Política de exclusão: usuário só pode excluir seus próprios preços
CREATE POLICY "custom_prices_delete_policy" ON custom_prices
    FOR DELETE
    TO authenticated
    USING (user_id = auth.uid());

-- =====================================================
-- POLÍTICAS PARA TABELA BUDGETS
-- Usuários só podem ver e modificar seus próprios orçamentos
-- =====================================================

-- Política de leitura: usuário só vê seus próprios orçamentos
CREATE POLICY "budgets_select_policy" ON budgets
    FOR SELECT
    TO authenticated
    USING (user_id = auth.uid());

-- Política de inserção: usuário só pode criar orçamentos para si mesmo
CREATE POLICY "budgets_insert_policy" ON budgets
    FOR INSERT
    TO authenticated
    WITH CHECK (user_id = auth.uid());

-- Política de atualização: usuário só pode atualizar seus próprios orçamentos
CREATE POLICY "budgets_update_policy" ON budgets
    FOR UPDATE
    TO authenticated
    USING (user_id = auth.uid())
    WITH CHECK (user_id = auth.uid());

-- Política de exclusão: usuário só pode excluir seus próprios orçamentos
CREATE POLICY "budgets_delete_policy" ON budgets
    FOR DELETE
    TO authenticated
    USING (user_id = auth.uid());

-- =====================================================
-- POLÍTICAS PARA TABELA BUDGET_ITEMS
-- Usuários só podem ver e modificar itens de seus próprios orçamentos
-- =====================================================

-- Política de leitura: usuário só vê itens de seus próprios orçamentos
CREATE POLICY "budget_items_select_policy" ON budget_items
    FOR SELECT
    TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM budgets 
            WHERE budgets.id = budget_items.budget_id 
            AND budgets.user_id = auth.uid()
        )
    );

-- Política de inserção: usuário só pode criar itens em seus próprios orçamentos
CREATE POLICY "budget_items_insert_policy" ON budget_items
    FOR INSERT
    TO authenticated
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM budgets 
            WHERE budgets.id = budget_items.budget_id 
            AND budgets.user_id = auth.uid()
        )
    );

-- Política de atualização: usuário só pode atualizar itens de seus próprios orçamentos
CREATE POLICY "budget_items_update_policy" ON budget_items
    FOR UPDATE
    TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM budgets 
            WHERE budgets.id = budget_items.budget_id 
            AND budgets.user_id = auth.uid()
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM budgets 
            WHERE budgets.id = budget_items.budget_id 
            AND budgets.user_id = auth.uid()
        )
    );

-- Política de exclusão: usuário só pode excluir itens de seus próprios orçamentos
CREATE POLICY "budget_items_delete_policy" ON budget_items
    FOR DELETE
    TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM budgets 
            WHERE budgets.id = budget_items.budget_id 
            AND budgets.user_id = auth.uid()
        )
    );

-- =====================================================
-- POLÍTICAS PARA TABELA BUDGET_HISTORY
-- Usuários só podem ver histórico de seus próprios orçamentos
-- =====================================================

-- Política de leitura: usuário só vê histórico de seus próprios orçamentos
CREATE POLICY "budget_history_select_policy" ON budget_history
    FOR SELECT
    TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM budgets 
            WHERE budgets.id = budget_history.budget_id 
            AND budgets.user_id = auth.uid()
        )
    );

-- Política de inserção: sistema pode inserir histórico para orçamentos do usuário
CREATE POLICY "budget_history_insert_policy" ON budget_history
    FOR INSERT
    TO authenticated
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM budgets 
            WHERE budgets.id = budget_history.budget_id 
            AND budgets.user_id = auth.uid()
        )
        AND user_id = auth.uid()
    );

-- =====================================================
-- POLÍTICAS PARA VIEWS
-- =====================================================

-- As views herdam automaticamente as políticas das tabelas base
-- Mas vamos criar políticas específicas para maior controle

-- Política para materials_with_custom_prices
CREATE POLICY "materials_with_custom_prices_select_policy" ON materials_with_custom_prices
    FOR SELECT
    TO authenticated
    USING (
        is_active = true 
        AND (
            custom_price_user_id IS NULL 
            OR custom_price_user_id = auth.uid()
        )
    );

-- =====================================================
-- FUNÇÕES DE SEGURANÇA AUXILIARES
-- =====================================================

-- Função para verificar se usuário é admin
CREATE OR REPLACE FUNCTION is_admin()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM auth.users 
        WHERE id = auth.uid() 
        AND raw_user_meta_data->>'role' = 'admin'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Função para verificar se usuário é dono do orçamento
CREATE OR REPLACE FUNCTION is_budget_owner(budget_uuid UUID)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM budgets 
        WHERE id = budget_uuid 
        AND user_id = auth.uid()
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- GRANTS E PERMISSÕES
-- =====================================================

-- Conceder permissões básicas para usuários autenticados
GRANT USAGE ON SCHEMA public TO authenticated;
GRANT ALL ON ALL TABLES IN SCHEMA public TO authenticated;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO authenticated;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO authenticated;

-- Conceder permissões para usuários anônimos (apenas leitura de materiais)
GRANT USAGE ON SCHEMA public TO anon;
GRANT SELECT ON materials TO anon;

-- =====================================================
-- TRIGGERS DE AUDITORIA
-- =====================================================

-- Função para registrar mudanças no histórico
CREATE OR REPLACE FUNCTION log_budget_changes()
RETURNS TRIGGER AS $$
DECLARE
    changes_json JSONB;
BEGIN
    IF TG_OP = 'UPDATE' THEN
        changes_json := jsonb_build_object(
            'old', to_jsonb(OLD),
            'new', to_jsonb(NEW)
        );
        
        INSERT INTO budget_history (budget_id, action, changes, user_id)
        VALUES (NEW.id, 'updated', changes_json, auth.uid());
        
        RETURN NEW;
    ELSIF TG_OP = 'INSERT' THEN
        changes_json := to_jsonb(NEW);
        
        INSERT INTO budget_history (budget_id, action, changes, user_id)
        VALUES (NEW.id, 'created', changes_json, auth.uid());
        
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        changes_json := to_jsonb(OLD);
        
        INSERT INTO budget_history (budget_id, action, changes, user_id)
        VALUES (OLD.id, 'deleted', changes_json, auth.uid());
        
        RETURN OLD;
    END IF;
    
    RETURN NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger para auditoria de orçamentos
CREATE TRIGGER budget_audit_trigger
    AFTER INSERT OR UPDATE OR DELETE ON budgets
    FOR EACH ROW EXECUTE FUNCTION log_budget_changes();

COMMIT;

-- =====================================================
-- COMENTÁRIOS E DOCUMENTAÇÃO
-- =====================================================

COMMENT ON TABLE materials IS 'Tabela de materiais (chapas de zinco) - leitura pública, modificação apenas para admins';
COMMENT ON TABLE custom_prices IS 'Preços personalizados por usuário - isolamento total por user_id';
COMMENT ON TABLE budgets IS 'Orçamentos - isolamento total por user_id';
COMMENT ON TABLE budget_items IS 'Itens de orçamento - acesso baseado no dono do orçamento';
COMMENT ON TABLE budget_history IS 'Histórico de mudanças - acesso baseado no dono do orçamento';

COMMENT ON FUNCTION is_admin() IS 'Verifica se o usuário atual tem role de admin';
COMMENT ON FUNCTION is_budget_owner(UUID) IS 'Verifica se o usuário atual é dono do orçamento especificado';
COMMENT ON FUNCTION log_budget_changes() IS 'Registra mudanças nos orçamentos para auditoria';