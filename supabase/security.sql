-- =====================================================
-- POLÍTICAS DE SEGURANÇA RLS (ROW LEVEL SECURITY)
-- Supabase Security Policies
-- =====================================================

-- Habilitar RLS em todas as tabelas
ALTER TABLE materials ENABLE ROW LEVEL SECURITY;
ALTER TABLE custom_prices ENABLE ROW LEVEL SECURITY;
ALTER TABLE budgets ENABLE ROW LEVEL SECURITY;
ALTER TABLE budget_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE budget_history ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- POLÍTICAS PARA TABELA MATERIALS
-- =====================================================

-- Todos podem ler materiais ativos
CREATE POLICY "Materials are viewable by everyone" ON materials
    FOR SELECT USING (is_active = true);

-- Apenas usuários autenticados podem criar/editar materiais
CREATE POLICY "Authenticated users can insert materials" ON materials
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Authenticated users can update materials" ON materials
    FOR UPDATE USING (auth.role() = 'authenticated');

-- =====================================================
-- POLÍTICAS PARA TABELA CUSTOM_PRICES
-- =====================================================

-- Usuários só podem ver seus próprios preços personalizados
CREATE POLICY "Users can view own custom prices" ON custom_prices
    FOR SELECT USING (auth.uid() = user_id);

-- Usuários só podem inserir seus próprios preços personalizados
CREATE POLICY "Users can insert own custom prices" ON custom_prices
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Usuários só podem atualizar seus próprios preços personalizados
CREATE POLICY "Users can update own custom prices" ON custom_prices
    FOR UPDATE USING (auth.uid() = user_id);

-- Usuários só podem deletar seus próprios preços personalizados
CREATE POLICY "Users can delete own custom prices" ON custom_prices
    FOR DELETE USING (auth.uid() = user_id);

-- =====================================================
-- POLÍTICAS PARA TABELA BUDGETS
-- =====================================================

-- Usuários só podem ver seus próprios orçamentos
CREATE POLICY "Users can view own budgets" ON budgets
    FOR SELECT USING (auth.uid() = user_id);

-- Usuários só podem inserir orçamentos para si mesmos
CREATE POLICY "Users can insert own budgets" ON budgets
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Usuários só podem atualizar seus próprios orçamentos
CREATE POLICY "Users can update own budgets" ON budgets
    FOR UPDATE USING (auth.uid() = user_id);

-- Usuários só podem deletar seus próprios orçamentos
CREATE POLICY "Users can delete own budgets" ON budgets
    FOR DELETE USING (auth.uid() = user_id);

-- =====================================================
-- POLÍTICAS PARA TABELA BUDGET_ITEMS
-- =====================================================

-- Usuários só podem ver itens de seus próprios orçamentos
CREATE POLICY "Users can view own budget items" ON budget_items
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM budgets 
            WHERE budgets.id = budget_items.budget_id 
            AND budgets.user_id = auth.uid()
        )
    );

-- Usuários só podem inserir itens em seus próprios orçamentos
CREATE POLICY "Users can insert items in own budgets" ON budget_items
    FOR INSERT WITH CHECK (
        EXISTS (
            SELECT 1 FROM budgets 
            WHERE budgets.id = budget_items.budget_id 
            AND budgets.user_id = auth.uid()
        )
    );

-- Usuários só podem atualizar itens de seus próprios orçamentos
CREATE POLICY "Users can update own budget items" ON budget_items
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM budgets 
            WHERE budgets.id = budget_items.budget_id 
            AND budgets.user_id = auth.uid()
        )
    );

-- Usuários só podem deletar itens de seus próprios orçamentos
CREATE POLICY "Users can delete own budget items" ON budget_items
    FOR DELETE USING (
        EXISTS (
            SELECT 1 FROM budgets 
            WHERE budgets.id = budget_items.budget_id 
            AND budgets.user_id = auth.uid()
        )
    );

-- =====================================================
-- POLÍTICAS PARA TABELA BUDGET_HISTORY
-- =====================================================

-- Usuários só podem ver histórico de seus próprios orçamentos
CREATE POLICY "Users can view own budget history" ON budget_history
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM budgets 
            WHERE budgets.id = budget_history.budget_id 
            AND budgets.user_id = auth.uid()
        )
    );

-- Sistema pode inserir histórico (através de triggers)
CREATE POLICY "System can insert budget history" ON budget_history
    FOR INSERT WITH CHECK (true);

-- =====================================================
-- FUNÇÕES DE SEGURANÇA AUXILIARES
-- =====================================================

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

-- Função para verificar se usuário está autenticado
CREATE OR REPLACE FUNCTION is_authenticated()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN auth.uid() IS NOT NULL;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- POLÍTICAS PARA VIEWS
-- =====================================================

-- Política para view materials_with_custom_prices
CREATE POLICY "Users can view materials with their custom prices" ON materials_with_custom_prices
    FOR SELECT USING (
        is_active = true AND 
        (custom_price_user_id IS NULL OR custom_price_user_id = auth.uid())
    );

-- =====================================================
-- GRANTS E PERMISSÕES
-- =====================================================

-- Conceder acesso às tabelas para usuários autenticados
GRANT USAGE ON SCHEMA public TO authenticated;
GRANT ALL ON ALL TABLES IN SCHEMA public TO authenticated;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO authenticated;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO authenticated;

-- Conceder acesso às views
GRANT SELECT ON materials_with_custom_prices TO authenticated;
GRANT SELECT ON budget_details TO authenticated;

-- =====================================================
-- TRIGGERS PARA AUDITORIA
-- =====================================================

-- Função para registrar mudanças no histórico
CREATE OR REPLACE FUNCTION log_budget_changes()
RETURNS TRIGGER AS $$
DECLARE
    action_type VARCHAR(50);
    changes_data JSONB;
BEGIN
    -- Determinar tipo de ação
    IF TG_OP = 'INSERT' THEN
        action_type := 'created';
        changes_data := to_jsonb(NEW);
    ELSIF TG_OP = 'UPDATE' THEN
        action_type := 'updated';
        changes_data := jsonb_build_object(
            'old', to_jsonb(OLD),
            'new', to_jsonb(NEW)
        );
    ELSIF TG_OP = 'DELETE' THEN
        action_type := 'deleted';
        changes_data := to_jsonb(OLD);
    END IF;
    
    -- Inserir no histórico
    INSERT INTO budget_history (budget_id, action, changes, user_id)
    VALUES (
        COALESCE(NEW.id, OLD.id),
        action_type,
        changes_data,
        auth.uid()
    );
    
    RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger para auditoria de orçamentos
CREATE TRIGGER budget_audit_trigger
    AFTER INSERT OR UPDATE OR DELETE ON budgets
    FOR EACH ROW EXECUTE FUNCTION log_budget_changes();

COMMIT;