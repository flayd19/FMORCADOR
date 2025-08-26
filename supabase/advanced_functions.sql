-- =====================================================
-- FUNÇÕES SQL AVANÇADAS PARA CÁLCULOS E RELATÓRIOS
-- Execute após criar o esquema principal e políticas RLS
-- =====================================================

-- =====================================================
-- FUNÇÕES DE CÁLCULO DE LUCRO
-- =====================================================

-- Função para calcular lucro de um orçamento específico
CREATE OR REPLACE FUNCTION get_budget_profit_details(budget_uuid UUID)
RETURNS TABLE (
    budget_id UUID,
    total_default_price DECIMAL(12,2),
    total_custom_price DECIMAL(12,2),
    total_profit DECIMAL(12,2),
    profit_percentage DECIMAL(5,2),
    item_count INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        b.id,
        COALESCE(SUM(bi.default_total_price), 0) as total_default_price,
        COALESCE(SUM(bi.total_price), 0) as total_custom_price,
        COALESCE(SUM(bi.profit_amount), 0) as total_profit,
        CASE 
            WHEN COALESCE(SUM(bi.default_total_price), 0) > 0 
            THEN (COALESCE(SUM(bi.profit_amount), 0) / COALESCE(SUM(bi.default_total_price), 0)) * 100
            ELSE 0
        END as profit_percentage,
        COUNT(bi.id)::INTEGER as item_count
    FROM budgets b
    LEFT JOIN budget_items bi ON b.id = bi.budget_id
    WHERE b.id = budget_uuid
    AND b.user_id = auth.uid()
    GROUP BY b.id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Função para calcular lucro por material
CREATE OR REPLACE FUNCTION get_material_profit_analysis()
RETURNS TABLE (
    material_id UUID,
    material_name VARCHAR(255),
    total_quantity DECIMAL(10,3),
    total_default_revenue DECIMAL(12,2),
    total_custom_revenue DECIMAL(12,2),
    total_profit DECIMAL(12,2),
    avg_profit_percentage DECIMAL(5,2),
    usage_count INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        m.id,
        m.name,
        COALESCE(SUM(bi.quantity), 0) as total_quantity,
        COALESCE(SUM(bi.default_total_price), 0) as total_default_revenue,
        COALESCE(SUM(bi.total_price), 0) as total_custom_revenue,
        COALESCE(SUM(bi.profit_amount), 0) as total_profit,
        CASE 
            WHEN COALESCE(SUM(bi.default_total_price), 0) > 0 
            THEN (COALESCE(SUM(bi.profit_amount), 0) / COALESCE(SUM(bi.default_total_price), 0)) * 100
            ELSE 0
        END as avg_profit_percentage,
        COUNT(bi.id)::INTEGER as usage_count
    FROM materials m
    LEFT JOIN budget_items bi ON m.id = bi.material_id
    LEFT JOIN budgets b ON bi.budget_id = b.id
    WHERE b.user_id = auth.uid() OR b.user_id IS NULL
    GROUP BY m.id, m.name
    ORDER BY total_profit DESC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- FUNÇÕES DE RELATÓRIOS
-- =====================================================

-- Função para relatório mensal de vendas
CREATE OR REPLACE FUNCTION get_monthly_sales_report(year_param INTEGER, month_param INTEGER)
RETURNS TABLE (
    budget_count INTEGER,
    total_revenue DECIMAL(12,2),
    total_profit DECIMAL(12,2),
    avg_profit_percentage DECIMAL(5,2),
    top_material VARCHAR(255),
    total_items INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        COUNT(DISTINCT b.id)::INTEGER as budget_count,
        COALESCE(SUM(b.total_amount), 0) as total_revenue,
        COALESCE(SUM(b.profit_amount), 0) as total_profit,
        CASE 
            WHEN COALESCE(SUM(b.default_total), 0) > 0 
            THEN (COALESCE(SUM(b.profit_amount), 0) / COALESCE(SUM(b.default_total), 0)) * 100
            ELSE 0
        END as avg_profit_percentage,
        (
            SELECT m.name 
            FROM budget_items bi2
            JOIN materials m ON bi2.material_id = m.id
            JOIN budgets b2 ON bi2.budget_id = b2.id
            WHERE b2.user_id = auth.uid()
            AND EXTRACT(YEAR FROM b2.created_at) = year_param
            AND EXTRACT(MONTH FROM b2.created_at) = month_param
            GROUP BY m.id, m.name
            ORDER BY SUM(bi2.quantity) DESC
            LIMIT 1
        ) as top_material,
        COUNT(bi.id)::INTEGER as total_items
    FROM budgets b
    LEFT JOIN budget_items bi ON b.id = bi.budget_id
    WHERE b.user_id = auth.uid()
    AND EXTRACT(YEAR FROM b.created_at) = year_param
    AND EXTRACT(MONTH FROM b.created_at) = month_param;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Função para relatório de clientes
CREATE OR REPLACE FUNCTION get_client_report()
RETURNS TABLE (
    client_name VARCHAR(255),
    client_phone VARCHAR(50),
    client_neighborhood VARCHAR(255),
    budget_count INTEGER,
    total_spent DECIMAL(12,2),
    avg_budget_value DECIMAL(12,2),
    last_budget_date TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        b.client_name,
        b.client_phone,
        b.client_neighborhood,
        COUNT(b.id)::INTEGER as budget_count,
        COALESCE(SUM(b.total_amount), 0) as total_spent,
        COALESCE(AVG(b.total_amount), 0) as avg_budget_value,
        MAX(b.created_at) as last_budget_date
    FROM budgets b
    WHERE b.user_id = auth.uid()
    AND b.client_name IS NOT NULL
    AND b.client_name != ''
    GROUP BY b.client_name, b.client_phone, b.client_neighborhood
    ORDER BY total_spent DESC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- FUNÇÕES DE ANÁLISE DE PREÇOS
-- =====================================================

-- Função para comparar preços padrão vs personalizados
CREATE OR REPLACE FUNCTION get_price_comparison_analysis()
RETURNS TABLE (
    material_id UUID,
    material_name VARCHAR(255),
    default_price DECIMAL(10,2),
    custom_price DECIMAL(10,2),
    price_difference DECIMAL(10,2),
    price_difference_percentage DECIMAL(5,2),
    usage_frequency INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        m.id,
        m.name,
        m.default_price,
        cp.custom_price,
        (cp.custom_price - m.default_price) as price_difference,
        CASE 
            WHEN m.default_price > 0 
            THEN ((cp.custom_price - m.default_price) / m.default_price) * 100
            ELSE 0
        END as price_difference_percentage,
        (
            SELECT COUNT(bi.id)::INTEGER
            FROM budget_items bi
            JOIN budgets b ON bi.budget_id = b.id
            WHERE bi.material_id = m.id
            AND b.user_id = auth.uid()
        ) as usage_frequency
    FROM materials m
    LEFT JOIN custom_prices cp ON m.id = cp.material_id AND cp.user_id = auth.uid()
    WHERE cp.custom_price IS NOT NULL
    ORDER BY usage_frequency DESC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- FUNÇÕES DE OTIMIZAÇÃO DE PREÇOS
-- =====================================================

-- Função para sugerir ajustes de preços baseado no histórico
CREATE OR REPLACE FUNCTION get_price_optimization_suggestions()
RETURNS TABLE (
    material_id UUID,
    material_name VARCHAR(255),
    current_custom_price DECIMAL(10,2),
    suggested_price DECIMAL(10,2),
    potential_profit_increase DECIMAL(12,2),
    confidence_score DECIMAL(3,2)
) AS $$
BEGIN
    RETURN QUERY
    WITH material_stats AS (
        SELECT 
            m.id,
            m.name,
            cp.custom_price as current_price,
            AVG(bi.unit_price) as avg_selling_price,
            COUNT(bi.id) as usage_count,
            SUM(bi.quantity) as total_quantity
        FROM materials m
        LEFT JOIN custom_prices cp ON m.id = cp.material_id AND cp.user_id = auth.uid()
        LEFT JOIN budget_items bi ON m.id = bi.material_id
        LEFT JOIN budgets b ON bi.budget_id = b.id
        WHERE b.user_id = auth.uid()
        AND cp.custom_price IS NOT NULL
        GROUP BY m.id, m.name, cp.custom_price
        HAVING COUNT(bi.id) >= 3  -- Apenas materiais com uso significativo
    )
    SELECT 
        ms.id,
        ms.name,
        ms.current_price,
        ROUND(ms.avg_selling_price * 0.95, 2) as suggested_price,  -- 5% de margem de segurança
        (ms.total_quantity * (ms.avg_selling_price * 0.95 - ms.current_price)) as potential_profit_increase,
        CASE 
            WHEN ms.usage_count >= 10 THEN 0.95
            WHEN ms.usage_count >= 5 THEN 0.80
            ELSE 0.65
        END as confidence_score
    FROM material_stats ms
    WHERE ms.avg_selling_price * 0.95 > ms.current_price  -- Apenas sugestões de aumento
    ORDER BY potential_profit_increase DESC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- FUNÇÕES DE DASHBOARD
-- =====================================================

-- Função para dados do dashboard principal
CREATE OR REPLACE FUNCTION get_dashboard_data()
RETURNS TABLE (
    total_budgets INTEGER,
    total_revenue DECIMAL(12,2),
    total_profit DECIMAL(12,2),
    avg_profit_margin DECIMAL(5,2),
    budgets_this_month INTEGER,
    revenue_this_month DECIMAL(12,2),
    profit_this_month DECIMAL(12,2),
    top_client VARCHAR(255),
    most_used_material VARCHAR(255)
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        COUNT(DISTINCT b.id)::INTEGER as total_budgets,
        COALESCE(SUM(b.total_amount), 0) as total_revenue,
        COALESCE(SUM(b.profit_amount), 0) as total_profit,
        CASE 
            WHEN COALESCE(SUM(b.default_total), 0) > 0 
            THEN (COALESCE(SUM(b.profit_amount), 0) / COALESCE(SUM(b.default_total), 0)) * 100
            ELSE 0
        END as avg_profit_margin,
        (
            SELECT COUNT(*)::INTEGER 
            FROM budgets b2 
            WHERE b2.user_id = auth.uid()
            AND EXTRACT(YEAR FROM b2.created_at) = EXTRACT(YEAR FROM NOW())
            AND EXTRACT(MONTH FROM b2.created_at) = EXTRACT(MONTH FROM NOW())
        ) as budgets_this_month,
        (
            SELECT COALESCE(SUM(b3.total_amount), 0)
            FROM budgets b3 
            WHERE b3.user_id = auth.uid()
            AND EXTRACT(YEAR FROM b3.created_at) = EXTRACT(YEAR FROM NOW())
            AND EXTRACT(MONTH FROM b3.created_at) = EXTRACT(MONTH FROM NOW())
        ) as revenue_this_month,
        (
            SELECT COALESCE(SUM(b4.profit_amount), 0)
            FROM budgets b4 
            WHERE b4.user_id = auth.uid()
            AND EXTRACT(YEAR FROM b4.created_at) = EXTRACT(YEAR FROM NOW())
            AND EXTRACT(MONTH FROM b4.created_at) = EXTRACT(MONTH FROM NOW())
        ) as profit_this_month,
        (
            SELECT b5.client_name
            FROM budgets b5
            WHERE b5.user_id = auth.uid()
            AND b5.client_name IS NOT NULL
            GROUP BY b5.client_name
            ORDER BY SUM(b5.total_amount) DESC
            LIMIT 1
        ) as top_client,
        (
            SELECT m.name
            FROM budget_items bi
            JOIN materials m ON bi.material_id = m.id
            JOIN budgets b6 ON bi.budget_id = b6.id
            WHERE b6.user_id = auth.uid()
            GROUP BY m.id, m.name
            ORDER BY SUM(bi.quantity) DESC
            LIMIT 1
        ) as most_used_material
    FROM budgets b
    WHERE b.user_id = auth.uid();
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- FUNÇÕES DE BACKUP E EXPORTAÇÃO
-- =====================================================

-- Função para exportar dados do usuário
CREATE OR REPLACE FUNCTION export_user_data()
RETURNS JSONB AS $$
DECLARE
    result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'user_id', auth.uid(),
        'export_date', NOW(),
        'budgets', (
            SELECT jsonb_agg(
                jsonb_build_object(
                    'id', b.id,
                    'title', b.title,
                    'client_name', b.client_name,
                    'client_phone', b.client_phone,
                    'client_address', CONCAT(b.client_street, ', ', b.client_number, ' - ', b.client_neighborhood),
                    'total_amount', b.total_amount,
                    'profit_amount', b.profit_amount,
                    'created_at', b.created_at,
                    'items', (
                        SELECT jsonb_agg(
                            jsonb_build_object(
                                'material_name', m.name,
                                'piece_type', bi.piece_type,
                                'sheet_width', bi.sheet_width,
                                'quantity', bi.quantity,
                                'unit_price', bi.unit_price,
                                'total_price', bi.total_price
                            )
                        )
                        FROM budget_items bi
                        JOIN materials m ON bi.material_id = m.id
                        WHERE bi.budget_id = b.id
                    )
                )
            )
            FROM budgets b
            WHERE b.user_id = auth.uid()
        ),
        'custom_prices', (
            SELECT jsonb_agg(
                jsonb_build_object(
                    'material_name', m.name,
                    'default_price', m.default_price,
                    'custom_price', cp.custom_price,
                    'notes', cp.notes
                )
            )
            FROM custom_prices cp
            JOIN materials m ON cp.material_id = m.id
            WHERE cp.user_id = auth.uid()
        )
    ) INTO result;
    
    RETURN result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

COMMIT;

-- =====================================================
-- COMENTÁRIOS E DOCUMENTAÇÃO
-- =====================================================

COMMENT ON FUNCTION get_budget_profit_details(UUID) IS 'Retorna detalhes de lucro para um orçamento específico';
COMMENT ON FUNCTION get_material_profit_analysis() IS 'Análise de lucro por material para o usuário atual';
COMMENT ON FUNCTION get_monthly_sales_report(INTEGER, INTEGER) IS 'Relatório de vendas mensais com estatísticas detalhadas';
COMMENT ON FUNCTION get_client_report() IS 'Relatório de clientes com histórico de compras';
COMMENT ON FUNCTION get_price_comparison_analysis() IS 'Comparação entre preços padrão e personalizados';
COMMENT ON FUNCTION get_price_optimization_suggestions() IS 'Sugestões de otimização de preços baseadas no histórico';
COMMENT ON FUNCTION get_dashboard_data() IS 'Dados consolidados para o dashboard principal';
COMMENT ON FUNCTION export_user_data() IS 'Exporta todos os dados do usuário em formato JSON';