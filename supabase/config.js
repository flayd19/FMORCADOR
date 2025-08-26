// =====================================================
// CONFIGURAÇÃO DO SUPABASE
// Supabase Configuration File
// =====================================================

// Importar a biblioteca do Supabase
import { createClient } from '@supabase/supabase-js';

// =====================================================
// VARIÁVEIS DE AMBIENTE
// =====================================================

// URL do projeto Supabase
const SUPABASE_URL = process.env.SUPABASE_URL || 'https://your-project.supabase.co';

// Chave pública (anon key) do Supabase
const SUPABASE_ANON_KEY = process.env.SUPABASE_ANON_KEY || 'your-anon-key-here';

// Chave de serviço (service role key) - apenas para operações administrativas
const SUPABASE_SERVICE_KEY = process.env.SUPABASE_SERVICE_KEY || 'your-service-key-here';

// =====================================================
// CONFIGURAÇÕES DO CLIENTE
// =====================================================

// Configurações padrão do cliente Supabase
const supabaseConfig = {
    auth: {
        autoRefreshToken: true,
        persistSession: true,
        detectSessionInUrl: true,
        flowType: 'pkce'
    },
    db: {
        schema: 'public'
    },
    realtime: {
        params: {
            eventsPerSecond: 10
        }
    }
};

// =====================================================
// CLIENTES SUPABASE
// =====================================================

// Cliente principal (com chave anônima)
export const supabase = createClient(SUPABASE_URL, SUPABASE_ANON_KEY, supabaseConfig);

// Cliente administrativo (com chave de serviço) - usar apenas no servidor
export const supabaseAdmin = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY, {
    auth: {
        autoRefreshToken: false,
        persistSession: false
    }
});

// =====================================================
// FUNÇÕES DE AUTENTICAÇÃO
// =====================================================

// Função para fazer login
export const signIn = async (email, password) => {
    try {
        const { data, error } = await supabase.auth.signInWithPassword({
            email,
            password
        });
        
        if (error) throw error;
        return { success: true, data };
    } catch (error) {
        console.error('Erro no login:', error.message);
        return { success: false, error: error.message };
    }
};

// Função para fazer cadastro
export const signUp = async (email, password, userData = {}) => {
    try {
        const { data, error } = await supabase.auth.signUp({
            email,
            password,
            options: {
                data: userData
            }
        });
        
        if (error) throw error;
        return { success: true, data };
    } catch (error) {
        console.error('Erro no cadastro:', error.message);
        return { success: false, error: error.message };
    }
};

// Função para fazer logout
export const signOut = async () => {
    try {
        const { error } = await supabase.auth.signOut();
        if (error) throw error;
        return { success: true };
    } catch (error) {
        console.error('Erro no logout:', error.message);
        return { success: false, error: error.message };
    }
};

// Função para obter usuário atual
export const getCurrentUser = async () => {
    try {
        const { data: { user }, error } = await supabase.auth.getUser();
        if (error) throw error;
        return { success: true, user };
    } catch (error) {
        console.error('Erro ao obter usuário:', error.message);
        return { success: false, error: error.message };
    }
};

// =====================================================
// FUNÇÕES DE MATERIAIS
// =====================================================

// Buscar todos os materiais
export const getMaterials = async () => {
    try {
        const { data, error } = await supabase
            .from('materials')
            .select('*')
            .eq('is_active', true)
            .order('category', { ascending: true })
            .order('name', { ascending: true });
        
        if (error) throw error;
        return { success: true, data };
    } catch (error) {
        console.error('Erro ao buscar materiais:', error.message);
        return { success: false, error: error.message };
    }
};

// Buscar materiais com preços personalizados
export const getMaterialsWithCustomPrices = async () => {
    try {
        const { data, error } = await supabase
            .from('materials_with_custom_prices')
            .select('*')
            .eq('is_active', true)
            .order('category', { ascending: true })
            .order('name', { ascending: true });
        
        if (error) throw error;
        return { success: true, data };
    } catch (error) {
        console.error('Erro ao buscar materiais com preços:', error.message);
        return { success: false, error: error.message };
    }
};

// =====================================================
// FUNÇÕES DE PREÇOS PERSONALIZADOS
// =====================================================

// Salvar preço personalizado
export const saveCustomPrice = async (materialId, customPrice, notes = '') => {
    try {
        const { data, error } = await supabase
            .from('custom_prices')
            .upsert({
                material_id: materialId,
                custom_price: customPrice,
                notes: notes
            }, {
                onConflict: 'material_id,user_id'
            });
        
        if (error) throw error;
        return { success: true, data };
    } catch (error) {
        console.error('Erro ao salvar preço personalizado:', error.message);
        return { success: false, error: error.message };
    }
};

// Obter preços personalizados do usuário
export const getCustomPrices = async () => {
    try {
        const { data, error } = await supabase
            .from('custom_prices')
            .select(`
                *,
                materials (
                    name,
                    category,
                    unit,
                    default_price
                )
            `);
        
        if (error) throw error;
        return { success: true, data };
    } catch (error) {
        console.error('Erro ao buscar preços personalizados:', error.message);
        return { success: false, error: error.message };
    }
};

// =====================================================
// FUNÇÕES DE ORÇAMENTOS
// =====================================================

// Criar novo orçamento
export const createBudget = async (budgetData) => {
    try {
        const { data, error } = await supabase
            .from('budgets')
            .insert(budgetData)
            .select()
            .single();
        
        if (error) throw error;
        return { success: true, data };
    } catch (error) {
        console.error('Erro ao criar orçamento:', error.message);
        return { success: false, error: error.message };
    }
};

// Buscar orçamentos do usuário
export const getBudgets = async (filters = {}) => {
    try {
        let query = supabase
            .from('budgets')
            .select(`
                *,
                budget_items (
                    id,
                    quantity,
                    total_price,
                    materials (
                        name,
                        category
                    )
                )
            `)
            .order('created_at', { ascending: false });
        
        // Aplicar filtros se fornecidos
        if (filters.status) {
            query = query.eq('status', filters.status);
        }
        if (filters.search) {
            query = query.or(`title.ilike.%${filters.search}%,client_name.ilike.%${filters.search}%`);
        }
        
        const { data, error } = await query;
        
        if (error) throw error;
        return { success: true, data };
    } catch (error) {
        console.error('Erro ao buscar orçamentos:', error.message);
        return { success: false, error: error.message };
    }
};

// Obter orçamento específico
export const getBudget = async (budgetId) => {
    try {
        const { data, error } = await supabase
            .from('budgets')
            .select(`
                *,
                budget_items (
                    *,
                    materials (
                        name,
                        category,
                        unit,
                        default_price
                    )
                )
            `)
            .eq('id', budgetId)
            .single();
        
        if (error) throw error;
        return { success: true, data };
    } catch (error) {
        console.error('Erro ao buscar orçamento:', error.message);
        return { success: false, error: error.message };
    }
};

// Atualizar orçamento
export const updateBudget = async (budgetId, updates) => {
    try {
        const { data, error } = await supabase
            .from('budgets')
            .update(updates)
            .eq('id', budgetId)
            .select()
            .single();
        
        if (error) throw error;
        return { success: true, data };
    } catch (error) {
        console.error('Erro ao atualizar orçamento:', error.message);
        return { success: false, error: error.message };
    }
};

// =====================================================
// FUNÇÕES DE ITENS DO ORÇAMENTO
// =====================================================

// Adicionar item ao orçamento
export const addBudgetItem = async (budgetId, itemData) => {
    try {
        const { data, error } = await supabase
            .from('budget_items')
            .insert({
                budget_id: budgetId,
                ...itemData
            })
            .select()
            .single();
        
        if (error) throw error;
        return { success: true, data };
    } catch (error) {
        console.error('Erro ao adicionar item:', error.message);
        return { success: false, error: error.message };
    }
};

// Atualizar item do orçamento
export const updateBudgetItem = async (itemId, updates) => {
    try {
        const { data, error } = await supabase
            .from('budget_items')
            .update(updates)
            .eq('id', itemId)
            .select()
            .single();
        
        if (error) throw error;
        return { success: true, data };
    } catch (error) {
        console.error('Erro ao atualizar item:', error.message);
        return { success: false, error: error.message };
    }
};

// Remover item do orçamento
export const removeBudgetItem = async (itemId) => {
    try {
        const { error } = await supabase
            .from('budget_items')
            .delete()
            .eq('id', itemId);
        
        if (error) throw error;
        return { success: true };
    } catch (error) {
        console.error('Erro ao remover item:', error.message);
        return { success: false, error: error.message };
    }
};

// =====================================================
// FUNÇÕES DE RELATÓRIOS
// =====================================================

// Obter estatísticas do usuário
export const getUserStatistics = async () => {
    try {
        const { data, error } = await supabase
            .rpc('get_user_statistics', {
                user_uuid: (await getCurrentUser()).user?.id
            });
        
        if (error) throw error;
        return { success: true, data: data[0] };
    } catch (error) {
        console.error('Erro ao buscar estatísticas:', error.message);
        return { success: false, error: error.message };
    }
};

// Obter materiais mais lucrativos
export const getTopProfitableMaterials = async (limit = 10) => {
    try {
        const { data, error } = await supabase
            .rpc('get_top_profitable_materials', {
                user_uuid: (await getCurrentUser()).user?.id,
                limit_count: limit
            });
        
        if (error) throw error;
        return { success: true, data };
    } catch (error) {
        console.error('Erro ao buscar materiais lucrativos:', error.message);
        return { success: false, error: error.message };
    }
};

// =====================================================
// CONFIGURAÇÕES DE TEMPO REAL
// =====================================================

// Subscrever mudanças em orçamentos
export const subscribeToBudgets = (callback) => {
    return supabase
        .channel('budgets')
        .on('postgres_changes', {
            event: '*',
            schema: 'public',
            table: 'budgets'
        }, callback)
        .subscribe();
};

// Subscrever mudanças em itens de orçamento
export const subscribeToBudgetItems = (budgetId, callback) => {
    return supabase
        .channel(`budget_items_${budgetId}`)
        .on('postgres_changes', {
            event: '*',
            schema: 'public',
            table: 'budget_items',
            filter: `budget_id=eq.${budgetId}`
        }, callback)
        .subscribe();
};

// =====================================================
// UTILITÁRIOS
// =====================================================

// Verificar conexão com Supabase
export const checkConnection = async () => {
    try {
        const { data, error } = await supabase
            .from('materials')
            .select('count')
            .limit(1);
        
        return { connected: !error, error: error?.message };
    } catch (error) {
        return { connected: false, error: error.message };
    }
};

// Exportar configurações
export const config = {
    url: SUPABASE_URL,
    anonKey: SUPABASE_ANON_KEY,
    serviceKey: SUPABASE_SERVICE_KEY
};

export default supabase;