-- =====================================================
-- FUNÇÕES SQL PARA CÁLCULOS E OPERAÇÕES AVANÇADAS
-- Supabase Database Functions
-- =====================================================

-- =====================================================
-- FUNÇÕES DE CÁLCULO DE LUCRO
-- =====================================================

-- Função para obter preço efetivo de um material para um usuário
CREATE OR REPLACE FUNCTION get_effective_price(material_uuid UUID, user_uuid UUID)
RETURNS DECIMAL(10,2) AS $$
DECLARE
    custom_price_value DECIMAL(10,2);
    default_price_value DECIMAL(10,2);
BEGIN
    -- Buscar preço personalizado
    SELECT custom_price INTO custom_price_value
    FROM custom_prices 
    WHERE material_id = material_uuid AND user_id = user_uuid;
    
    -- Se não houver preço personalizado, usar o padrão
    IF custom_price_value IS NULL THEN
        SELECT default_price INTO default_price_value
        FROM materials 
        WHERE id = material_uuid AND is_active = true;
        
        RETURN default_price_value;
    ELSE
        RETURN custom_price_value;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Função para calcular lucro de um orçamento específico
CREATE OR REPLACE FUNCTION calculate_budget_profit(budget_uuid UUID)
RETURNS TABLE(
    total_custom DECIMAL(12,2),
    total_default DECIMAL(12,2),
    profit_amount DECIMAL(12,2),
    profit_percentage DECIMAL(5,2),
    item_count INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        COALESCE(SUM(bi.total_price), 0) as total_custom,
        COALESCE(SUM(bi.default_total_price), 0) as total_default,
        COALESCE(SUM(bi.profit_amount), 0) as profit_amount,
        CASE 
            WHEN COALESCE(SUM(bi.default_total_price), 0) > 0 
            THEN (COALESCE(SUM(bi.profit_amount), 0) / COALESCE(SUM(bi.default_total_price), 0)) * 100
            ELSE 0
        END as profit_percentage,
        COUNT(bi.id)::INTEGER as item_count
    FROM budget_items bi
    WHERE bi.budget_id = budget_uuid;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Função para obter relatório de lucro por categoria
CREATE OR REPLACE FUNCTION get_profit_by_category(budget_uuid UUID)
RETURNS TABLE(
    category VARCHAR(100),
    total_custom DECIMAL(12,2),
    total_default DECIMAL(12,2),
    profit_amount DECIMAL(12,2),
    profit_percentage DECIMAL(5,2),
    item_count INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        m.category,
        COALESCE(SUM(bi.total_price), 0) as total_custom,
        COALESCE(SUM(bi.default_total_price), 0) as total_default,
        COALESCE(SUM(bi.profit_amount), 0) as profit_amount,
        CASE 
            WHEN COALESCE(SUM(bi.default_total_price), 0) > 0 
            THEN (COALESCE(SUM(bi.profit_amount), 0) / COALESCE(SUM(bi.default_total_price), 0)) * 100
            ELSE 0
        END as profit_percentage,
        COUNT(bi.id)::INTEGER as item_count
    FROM budget_items bi
    JOIN materials m ON bi.material_id = m.id
    WHERE bi.budget_id = budget_uuid
    GROUP BY m.category
    ORDER BY profit_amount DESC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- FUNÇÕES DE RELATÓRIOS
-- =====================================================

-- Função para obter estatísticas do usuário
CREATE OR REPLACE FUNCTION get_user_statistics(user_uuid UUID)
RETURNS TABLE(
    total_budgets INTEGER,
    total_revenue DECIMAL(12,2),
    total_profit DECIMAL(12,2),
    avg_profit_percentage DECIMAL(5,2),
    budgets_this_month INTEGER,
    revenue_this_month DECIMAL(12,2)
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        COUNT(b.id)::INTEGER as total_budgets,
        COALESCE(SUM(b.total_amount), 0) as total_revenue,
        COALESCE(SUM(b.profit_amount), 0) as total_profit,
        CASE 
            WHEN COUNT(b.id) > 0 
            THEN COALESCE(AVG(b.profit_percentage), 0)
            ELSE 0
        END as avg_profit_percentage,
        COUNT(CASE WHEN b.created_at >= date_trunc('month', CURRENT_DATE) THEN 1 END)::INTEGER as budgets_this_month,
        COALESCE(SUM(CASE WHEN b.created_at >= date_trunc('month', CURRENT_DATE) THEN b.total_amount ELSE 0 END), 0) as revenue_this_month
    FROM budgets b
    WHERE b.user_id = user_uuid AND b.status != 'draft';
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Função para obter top materiais mais lucrativos
CREATE OR REPLACE FUNCTION get_top_profitable_materials(user_uuid UUID, limit_count INTEGER DEFAULT 10)
RETURNS TABLE(
    material_id UUID,
    material_name VARCHAR(255),
    category VARCHAR(100),
    times_used INTEGER,
    total_profit DECIMAL(12,2),
    avg_profit_per_use DECIMAL(12,2)
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        m.id as material_id,
        m.name as material_name,
        m.category,
        COUNT(bi.id)::INTEGER as times_used,
        COALESCE(SUM(bi.profit_amount), 0) as total_profit,
        CASE 
            WHEN COUNT(bi.id) > 0 
            THEN COALESCE(SUM(bi.profit_amount), 0) / COUNT(bi.id)
            ELSE 0
        END as avg_profit_per_use
    FROM materials m
    JOIN budget_items bi ON m.id = bi.material_id
    JOIN budgets b ON bi.budget_id = b.id
    WHERE b.user_id = user_uuid AND b.status != 'draft'
    GROUP BY m.id, m.name, m.category
    ORDER BY total_profit DESC
    LIMIT limit_count;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- FUNÇÕES DE MANIPULAÇÃO DE ORÇAMENTOS
-- =====================================================

-- Função para duplicar um orçamento
CREATE OR REPLACE FUNCTION duplicate_budget(original_budget_id UUID, new_title VARCHAR(255))
RETURNS UUID AS $$
DECLARE
    new_budget_id UUID;
    original_budget RECORD;
BEGIN
    -- Verificar se o usuário é dono do orçamento original
    IF NOT is_budget_owner(original_budget_id) THEN
        RAISE EXCEPTION 'Unauthorized: You can only duplicate your own budgets';
    END IF;
    
    -- Buscar dados do orçamento original
    SELECT * INTO original_budget FROM budgets WHERE id = original_budget_id;
    
    -- Criar novo orçamento
    INSERT INTO budgets (
        user_id, title, client_name, client_email, client_phone, description, status
    ) VALUES (
        auth.uid(), new_title, original_budget.client_name, 
        original_budget.client_email, original_budget.client_phone, 
        original_budget.description, 'draft'
    ) RETURNING id INTO new_budget_id;
    
    -- Copiar itens do orçamento
    INSERT INTO budget_items (
        budget_id, material_id, quantity, unit_price, default_unit_price,
        total_price, default_total_price, profit_amount, notes
    )
    SELECT 
        new_budget_id, material_id, quantity, unit_price, default_unit_price,
        total_price, default_total_price, profit_amount, notes
    FROM budget_items 
    WHERE budget_id = original_budget_id;
    
    -- Recalcular totais
    PERFORM calculate_budget_totals(new_budget_id);
    
    RETURN new_budget_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Função para finalizar orçamento
CREATE OR REPLACE FUNCTION finalize_budget(budget_uuid UUID)
RETURNS BOOLEAN AS $$
BEGIN
    -- Verificar se o usuário é dono do orçamento
    IF NOT is_budget_owner(budget_uuid) THEN
        RAISE EXCEPTION 'Unauthorized: You can only finalize your own budgets';
    END IF;
    
    -- Atualizar status e data de finalização
    UPDATE budgets SET 
        status = 'sent',
        finalized_at = NOW()
    WHERE id = budget_uuid;
    
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- FUNÇÕES DE BUSCA E FILTROS
-- =====================================================

-- Função para buscar materiais com filtros
CREATE OR REPLACE FUNCTION search_materials(
    search_term VARCHAR(255) DEFAULT NULL,
    category_filter VARCHAR(100) DEFAULT NULL,
    user_uuid UUID DEFAULT NULL
)
RETURNS TABLE(
    id UUID,
    name VARCHAR(255),
    category VARCHAR(100),
    unit VARCHAR(20),
    default_price DECIMAL(10,2),
    custom_price DECIMAL(10,2),
    effective_price DECIMAL(10,2),
    description TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        m.id,
        m.name,
        m.category,
        m.unit,
        m.default_price,
        cp.custom_price,
        COALESCE(cp.custom_price, m.default_price) as effective_price,
        m.description
    FROM materials m
    LEFT JOIN custom_prices cp ON m.id = cp.material_id AND cp.user_id = user_uuid
    WHERE m.is_active = true
        AND (search_term IS NULL OR m.name ILIKE '%' || search_term || '%')
        AND (category_filter IS NULL OR m.category = category_filter)
    ORDER BY m.category, m.name;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Função para buscar orçamentos com filtros
CREATE OR REPLACE FUNCTION search_budgets(
    user_uuid UUID,
    search_term VARCHAR(255) DEFAULT NULL,
    status_filter VARCHAR(50) DEFAULT NULL,
    date_from DATE DEFAULT NULL,
    date_to DATE DEFAULT NULL
)
RETURNS TABLE(
    id UUID,
    title VARCHAR(255),
    client_name VARCHAR(255),
    status VARCHAR(50),
    total_amount DECIMAL(12,2),
    profit_amount DECIMAL(12,2),
    profit_percentage DECIMAL(5,2),
    item_count INTEGER,
    created_at TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        b.id,
        b.title,
        b.client_name,
        b.status,
        b.total_amount,
        b.profit_amount,
        b.profit_percentage,
        COUNT(bi.id)::INTEGER as item_count,
        b.created_at
    FROM budgets b
    LEFT JOIN budget_items bi ON b.id = bi.budget_id
    WHERE b.user_id = user_uuid
        AND (search_term IS NULL OR 
             b.title ILIKE '%' || search_term || '%' OR 
             b.client_name ILIKE '%' || search_term || '%')
        AND (status_filter IS NULL OR b.status = status_filter)
        AND (date_from IS NULL OR b.created_at::DATE >= date_from)
        AND (date_to IS NULL OR b.created_at::DATE <= date_to)
    GROUP BY b.id
    ORDER BY b.created_at DESC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

COMMIT;