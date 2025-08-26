-- =====================================================
-- RESET E RECRIAÇÃO DO ESQUEMA DE BANCO DE DADOS
-- Execute este arquivo para resetar completamente o banco
-- =====================================================

-- Remover views primeiro (dependências)
DROP VIEW IF EXISTS budget_details CASCADE;
DROP VIEW IF EXISTS materials_with_custom_prices CASCADE;

-- Remover triggers
DROP TRIGGER IF EXISTS update_budget_totals_on_item_change ON budget_items;
DROP TRIGGER IF EXISTS calculate_budget_item_profit ON budget_items;
DROP TRIGGER IF EXISTS update_budget_items_updated_at ON budget_items;
DROP TRIGGER IF EXISTS update_budgets_updated_at ON budgets;
DROP TRIGGER IF EXISTS update_custom_prices_updated_at ON custom_prices;
DROP TRIGGER IF EXISTS update_materials_updated_at ON materials;

-- Remover funções
DROP FUNCTION IF EXISTS trigger_budget_totals() CASCADE;
DROP FUNCTION IF EXISTS calculate_item_profit() CASCADE;
DROP FUNCTION IF EXISTS calculate_budget_totals(UUID) CASCADE;
DROP FUNCTION IF EXISTS update_updated_at_column() CASCADE;

-- Remover tabelas na ordem correta (dependências)
DROP TABLE IF EXISTS budget_history CASCADE;
DROP TABLE IF EXISTS budget_items CASCADE;
DROP TABLE IF EXISTS budgets CASCADE;
DROP TABLE IF EXISTS custom_prices CASCADE;
DROP TABLE IF EXISTS materials CASCADE;

-- Agora recriar tudo
-- =====================================================
-- TABELA DE MATERIAIS (CHAPAS DE ZINCO)
-- =====================================================
CREATE TABLE materials (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    category VARCHAR(100) NOT NULL,
    unit VARCHAR(20) NOT NULL DEFAULT 'mt',
    default_price DECIMAL(10,2) NOT NULL,
    description TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Índices para performance
CREATE INDEX idx_materials_category ON materials(category);
CREATE INDEX idx_materials_name ON materials(name);
CREATE INDEX idx_materials_active ON materials(is_active);

-- =====================================================
-- TABELA DE PREÇOS PERSONALIZADOS
-- =====================================================
CREATE TABLE custom_prices (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    material_id UUID REFERENCES materials(id) ON DELETE CASCADE,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    custom_price DECIMAL(10,2) NOT NULL,
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(material_id, user_id)
);

-- Índices para performance
CREATE INDEX idx_custom_prices_material ON custom_prices(material_id);
CREATE INDEX idx_custom_prices_user ON custom_prices(user_id);

-- =====================================================
-- TABELA DE ORÇAMENTOS
-- =====================================================
CREATE TABLE budgets (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    title VARCHAR(255) NOT NULL,
    client_name VARCHAR(255),
    client_phone VARCHAR(50),
    client_street VARCHAR(255),
    client_number VARCHAR(50),
    client_reference VARCHAR(255),
    client_neighborhood VARCHAR(255),
    description TEXT,
    status VARCHAR(50) DEFAULT 'draft',
    total_amount DECIMAL(12,2) DEFAULT 0,
    default_total DECIMAL(12,2) DEFAULT 0,
    profit_amount DECIMAL(12,2) DEFAULT 0,
    profit_percentage DECIMAL(5,2) DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    finalized_at TIMESTAMP WITH TIME ZONE
);

-- Índices para performance
CREATE INDEX idx_budgets_user ON budgets(user_id);
CREATE INDEX idx_budgets_status ON budgets(status);
CREATE INDEX idx_budgets_created ON budgets(created_at);

-- =====================================================
-- TABELA DE ITENS DO ORÇAMENTO
-- =====================================================
CREATE TABLE budget_items (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    budget_id UUID REFERENCES budgets(id) ON DELETE CASCADE,
    material_id UUID REFERENCES materials(id) ON DELETE RESTRICT,
    piece_type VARCHAR(100) NOT NULL,
    sheet_width INTEGER NOT NULL,
    quantity DECIMAL(10,3) NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    default_unit_price DECIMAL(10,2) NOT NULL,
    total_price DECIMAL(12,2) NOT NULL,
    default_total_price DECIMAL(12,2) NOT NULL,
    profit_amount DECIMAL(12,2) DEFAULT 0,
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Índices para performance
CREATE INDEX idx_budget_items_budget ON budget_items(budget_id);
CREATE INDEX idx_budget_items_material ON budget_items(material_id);

-- =====================================================
-- TABELA DE HISTÓRICO DE ORÇAMENTOS
-- =====================================================
CREATE TABLE budget_history (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    budget_id UUID REFERENCES budgets(id) ON DELETE CASCADE,
    action VARCHAR(50) NOT NULL,
    changes JSONB,
    user_id UUID REFERENCES auth.users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Índice para performance
CREATE INDEX idx_budget_history_budget ON budget_history(budget_id);
CREATE INDEX idx_budget_history_created ON budget_history(created_at);

-- =====================================================
-- FUNÇÕES E TRIGGERS
-- =====================================================
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Triggers para atualização automática
CREATE TRIGGER update_materials_updated_at BEFORE UPDATE ON materials
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_custom_prices_updated_at BEFORE UPDATE ON custom_prices
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_budgets_updated_at BEFORE UPDATE ON budgets
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_budget_items_updated_at BEFORE UPDATE ON budget_items
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Função para calcular totais do orçamento
CREATE OR REPLACE FUNCTION calculate_budget_totals(budget_uuid UUID)
RETURNS VOID AS $$
DECLARE
    total_sum DECIMAL(12,2);
    default_sum DECIMAL(12,2);
    profit_sum DECIMAL(12,2);
    profit_perc DECIMAL(5,2);
BEGIN
    SELECT 
        COALESCE(SUM(total_price), 0),
        COALESCE(SUM(default_total_price), 0),
        COALESCE(SUM(profit_amount), 0)
    INTO total_sum, default_sum, profit_sum
    FROM budget_items 
    WHERE budget_id = budget_uuid;
    
    IF default_sum > 0 THEN
        profit_perc := (profit_sum / default_sum) * 100;
    ELSE
        profit_perc := 0;
    END IF;
    
    UPDATE budgets SET 
        total_amount = total_sum,
        default_total = default_sum,
        profit_amount = profit_sum,
        profit_percentage = profit_perc
    WHERE id = budget_uuid;
END;
$$ LANGUAGE plpgsql;

-- Função para calcular lucro de um item
CREATE OR REPLACE FUNCTION calculate_item_profit()
RETURNS TRIGGER AS $$
BEGIN
    NEW.profit_amount := NEW.total_price - NEW.default_total_price;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER calculate_budget_item_profit 
    BEFORE INSERT OR UPDATE ON budget_items
    FOR EACH ROW EXECUTE FUNCTION calculate_item_profit();

-- Trigger para recalcular totais do orçamento
CREATE OR REPLACE FUNCTION trigger_budget_totals()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        PERFORM calculate_budget_totals(OLD.budget_id);
        RETURN OLD;
    ELSE
        PERFORM calculate_budget_totals(NEW.budget_id);
        RETURN NEW;
    END IF;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_budget_totals_on_item_change
    AFTER INSERT OR UPDATE OR DELETE ON budget_items
    FOR EACH ROW EXECUTE FUNCTION trigger_budget_totals();

-- =====================================================
-- VIEWS
-- =====================================================
CREATE VIEW materials_with_custom_prices AS
SELECT 
    m.*,
    cp.custom_price,
    cp.user_id as custom_price_user_id,
    COALESCE(cp.custom_price, m.default_price) as effective_price
FROM materials m
LEFT JOIN custom_prices cp ON m.id = cp.material_id;

CREATE VIEW budget_details AS
SELECT 
    b.*,
    COUNT(bi.id) as item_count,
    u.email as user_email,
    CONCAT(b.client_street, ', ', b.client_number, ' - ', b.client_neighborhood) as client_full_address
FROM budgets b
LEFT JOIN budget_items bi ON b.id = bi.budget_id
LEFT JOIN auth.users u ON b.user_id = u.id
GROUP BY b.id, u.email;

-- =====================================================
-- DADOS INICIAIS (CHAPAS DE ZINCO)
-- =====================================================
INSERT INTO materials (name, category, unit, default_price, description) VALUES
('Chapa de Zinco 10cm', 'Chapas', 'mt', 3.60, 'Chapa de zinco galvanizado largura 10cm'),
('Chapa de Zinco 15cm', 'Chapas', 'mt', 5.30, 'Chapa de zinco galvanizado largura 15cm'),
('Chapa de Zinco 20cm', 'Chapas', 'mt', 7.15, 'Chapa de zinco galvanizado largura 20cm'),
('Chapa de Zinco 25cm', 'Chapas', 'mt', 8.85, 'Chapa de zinco galvanizado largura 25cm'),
('Chapa de Zinco 30cm', 'Chapas', 'mt', 10.60, 'Chapa de zinco galvanizado largura 30cm'),
('Chapa de Zinco 35cm', 'Chapas', 'mt', 12.40, 'Chapa de zinco galvanizado largura 35cm'),
('Chapa de Zinco 40cm', 'Chapas', 'mt', 14.25, 'Chapa de zinco galvanizado largura 40cm'),
('Chapa de Zinco 45cm', 'Chapas', 'mt', 15.95, 'Chapa de zinco galvanizado largura 45cm'),
('Chapa de Zinco 50cm', 'Chapas', 'mt', 17.80, 'Chapa de zinco galvanizado largura 50cm'),
('Chapa de Zinco 55cm', 'Chapas', 'mt', 19.55, 'Chapa de zinco galvanizado largura 55cm'),
('Chapa de Zinco 60cm', 'Chapas', 'mt', 21.35, 'Chapa de zinco galvanizado largura 60cm'),
('Chapa de Zinco 65cm', 'Chapas', 'mt', 23.00, 'Chapa de zinco galvanizado largura 65cm'),
('Chapa de Zinco 70cm', 'Chapas', 'mt', 24.80, 'Chapa de zinco galvanizado largura 70cm'),
('Chapa de Zinco 80cm', 'Chapas', 'mt', 28.30, 'Chapa de zinco galvanizado largura 80cm'),
('Chapa de Zinco 90cm', 'Chapas', 'mt', 32.40, 'Chapa de zinco galvanizado largura 90cm'),
('Chapa de Zinco 100cm', 'Chapas', 'mt', 35.50, 'Chapa de zinco galvanizado largura 100cm'),
('Chapa de Zinco 120cm', 'Chapas', 'mt', 42.50, 'Chapa de zinco galvanizado largura 120cm');

COMMIT;