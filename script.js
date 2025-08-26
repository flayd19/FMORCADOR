// Dados globais da aplicação
let currentBudget = {
    client: {},
    items: [],
    total: 0
};

// Função para formatar valores monetários no padrão brasileiro
function formatCurrency(value) {
    return value.toLocaleString('pt-BR', {
        minimumFractionDigits: 2,
        maximumFractionDigits: 2
    }) + 'R$';
}

// Preços das chapas por largura (em CM) - valores padrão (não editáveis)
const chapaPricesDefault = {
    '10': 3.60,
    '15': 5.30,
    '20': 7.15,
    '25': 8.85,
    '30': 10.60,
    '35': 12.40,
    '40': 14.25,
    '45': 15.95,
    '50': 17.80,
    '55': 19.55,
    '60': 21.35,
    '65': 23.00,
    '70': 24.80,
    '80': 28.30,
    '90': 32.40,
    '100': 35.50,
    '120': 42.50
};

// Preços personalizados (editáveis pelo usuário)
let customChapaPrices = {};

// Função para obter preços ativos (personalizado se existir, senão padrão)
function getActivePrice(width) {
    return customChapaPrices[width] !== undefined ? customChapaPrices[width] : chapaPricesDefault[width];
}

// Função para obter todos os preços ativos
function getActivePrices() {
    const activePrices = {};
    Object.keys(chapaPricesDefault).forEach(width => {
        activePrices[width] = getActivePrice(width);
    });
    return activePrices;
}

// Compatibilidade: manter chapaPrices como referência aos preços ativos
const chapaPrices = new Proxy({}, {
    get: function(target, prop) {
        return getActivePrice(prop);
    },
    ownKeys: function(target) {
        return Object.keys(chapaPricesDefault);
    },
    has: function(target, prop) {
        return prop in chapaPricesDefault;
    }
});

// Inicialização da aplicação
document.addEventListener('DOMContentLoaded', function() {
    loadCustomTable(); // Carregar tabela personalizada primeiro
    initializeApp();
    setupEventListeners();
    populateWidthOptions();
    loadRecentBudgets();
    initializeBottomHUD();
});

// Inicializar aplicação
function initializeApp() {
    showPage('home-page');
    resetCurrentBudget();
}

// Configurar event listeners
function setupEventListeners() {
    // Função mais simples e segura
    try {
        // Apenas configurar event listeners que são essenciais para a navegação
        document.addEventListener('click', function(e) {
            if (e.target.id === 'btn-back-home') {
                showPage('home-page');
            } else if (e.target.id === 'btn-back-client') {
                showPage('client-page');
            }
        });
        
        // Event listeners para formulários usando delegação de eventos
        document.addEventListener('submit', function(e) {
            if (e.target.id === 'client-form') {
                handleClientSubmit(e);
            } else if (e.target.id === 'item-form') {
                handleItemSubmit(e);
            }
        });
        
        // Event listeners para inputs usando delegação de eventos
        document.addEventListener('input', function(e) {
            if (e.target.id === 'item-mt') {
                updateCalculation();
            } else if (e.target.id === 'client-phone') {
                applyPhoneMask(e);
            }
        });
        
        document.addEventListener('change', function(e) {
            if (e.target.id === 'larguraChapa') {
                updateCalculation();
            }
        });
        
        document.addEventListener('click', function(e) {
            if (e.target.id === 'btn-finish-budget') {
                finalizeBudget();
            } else if (e.target.id === 'btn-new-budget') {
                resetCurrentBudget();
                showPage('home-page');
            } else if (e.target.id === 'btn-save-budget') {
                saveBudgetToFile();
            }
        });
    } catch (error) {
        console.log('Erro ao configurar event listeners:', error);
    }
}

// Mostrar página específica
function showPage(pageId) {
    // Esconder todas as páginas
    document.querySelectorAll('.page').forEach(page => {
        page.classList.remove('active');
    });
    
    // Mostrar página solicitada
    document.getElementById(pageId).classList.add('active');
    
    // Atualizar aba ativa do HUD
    updateActiveHUDTab(pageId);
}

// Resetar orçamento atual
function resetCurrentBudget() {
    currentBudget = {
        client: {},
        items: [],
        total: 0
    };
    
    // Limpar formulários
    document.getElementById('client-form').reset();
    document.getElementById('item-form').reset();
    
    // Limpar displays
    updateItemsList();
    updateBudgetTotal();
    
    // Só atualizar cálculo se estivermos na página de itens
    if (document.getElementById('item-mt')) {
        updateCalculation();
    }
}

// Preencher opções de largura
function populateWidthOptions() {
    const select = document.getElementById('larguraChapa');
    if (!select) return;
    
    // Limpar opções existentes (exceto a primeira)
    while (select.children.length > 1) {
        select.removeChild(select.lastChild);
    }
    
    Object.keys(chapaPricesDefault).forEach(width => {
        const option = document.createElement('option');
        option.value = width;
        const activePrice = getActivePrice(width);
        option.textContent = `${width} CM - R$ ${activePrice.toFixed(2)}/MT`;
        select.appendChild(option);
    });
}

// Manipular submissão do formulário de cliente
function handleClientSubmit(e) {
    e.preventDefault();
    
    const formData = new FormData(e.target);
    
    // Formar endereço completo
    const street = formData.get('street');
    const number = formData.get('number');
    const reference = formData.get('reference');
    const neighborhood = formData.get('neighborhood');
    
    let fullAddress = `${street}, ${number}`;
    if (reference && reference.trim()) {
        fullAddress += ` - ${reference}`;
    }
    fullAddress += ` - ${neighborhood}`;
    
    currentBudget.client = {
        name: formData.get('name'),
        phone: formData.get('phone'),
        street: street,
        number: number,
        reference: reference,
        neighborhood: neighborhood,
        address: fullAddress
    };
    
    // Mostrar nome do cliente na página de itens
    document.getElementById('display-client-name').textContent = currentBudget.client.name;
    
    // Ir para página de itens
    showPage('items-page');
    
    // Mostrar mensagem de sucesso
    showMessage('Cliente cadastrado com sucesso!', 'success');
}

// Manipular submissão do formulário de item
function handleItemSubmit(e) {
    e.preventDefault();
    
    const formData = new FormData(e.target);
    
    const mt = parseFloat(formData.get('mt').replace(',', '.'));
    const type = formData.get('type');
    const width = formData.get('width');
    const defaultPrice = chapaPricesDefault[width];
    const customPrice = getActivePrice(width);
    const total = mt * customPrice;
    const defaultTotal = mt * defaultPrice;
    const profit = total - defaultTotal;
    
    const item = {
        id: Date.now(),
        mt: mt,
        type: type,
        width: width,
        pricePerMt: customPrice,
        defaultPricePerMt: defaultPrice,
        total: total,
        defaultTotal: defaultTotal,
        profit: profit
    };
    
    currentBudget.items.push(item);
    currentBudget.total += total;
    
    // Atualizar displays
    updateItemsList();
    updateBudgetTotal();
    
    // Limpar formulário
    e.target.reset();
    updateCalculation();
    
    // Habilitar botão de finalizar
    document.getElementById('btn-finish-budget').disabled = false;
    
    // Mostrar mensagem de sucesso
    showMessage('Item adicionado com sucesso!', 'success');
}

// Atualizar cálculo em tempo real
function updateCalculation() {
    const mtElement = document.getElementById('item-mt');
    const widthElement = document.getElementById('larguraChapa');
    const mtDisplay = document.getElementById('calc-mt');
    const priceDisplay = document.getElementById('calc-price');
    const totalDisplay = document.getElementById('calc-total');
    
    // Verificar se os elementos existem antes de acessá-los
    if (!mtElement || !widthElement || !mtDisplay || !priceDisplay || !totalDisplay) {
        return;
    }
    
    const mt = parseFloat(mtElement.value.replace(',', '.')) || 0;
    const width = widthElement.value;
    
    mtDisplay.textContent = `${mt.toFixed(2)} MT`;
    
    if (width && chapaPricesDefault[width]) {
        const defaultPrice = chapaPricesDefault[width];
        const customPrice = getActivePrice(width);
        const total = mt * customPrice;
        
        priceDisplay.textContent = formatCurrency(customPrice);
        totalDisplay.textContent = formatCurrency(total);
        
        // Mostrar informações de lucro se houver diferença
        updateProfitDisplay(mt, width, defaultPrice, customPrice);
    } else {
        priceDisplay.textContent = formatCurrency(0);
        totalDisplay.textContent = formatCurrency(0);
        hideProfitDisplay();
    }
}

// Função para atualizar display de lucro
function updateProfitDisplay(mt, width, defaultPrice, customPrice) {
    let profitDisplay = document.getElementById('profit-display');
    
    // Criar elemento de lucro se não existir
    if (!profitDisplay) {
        const calcContainer = document.querySelector('.calculation-display');
        if (calcContainer) {
            profitDisplay = document.createElement('div');
            profitDisplay.id = 'profit-display';
            profitDisplay.className = 'profit-info';
            calcContainer.appendChild(profitDisplay);
        }
    }
    
    if (profitDisplay) {
        const defaultTotal = mt * defaultPrice;
        const customTotal = mt * customPrice;
        const profit = customTotal - defaultTotal;
        
        if (Math.abs(profit) > 0.01) { // Mostrar apenas se houver diferença significativa
            const profitPercentage = defaultTotal > 0 ? ((profit / defaultTotal) * 100) : 0;
            
            profitDisplay.innerHTML = `
                <div class="profit-header">💰 Análise de Lucro</div>
                <div class="profit-item">
                    <span>Preço Padrão:</span>
                    <span>${formatCurrency(defaultPrice)}/MT</span>
                </div>
                <div class="profit-item">
                    <span>Preço Personalizado:</span>
                    <span>${formatCurrency(customPrice)}/MT</span>
                </div>
                <div class="profit-item">
                    <span>Total Padrão:</span>
                    <span>${formatCurrency(defaultTotal)}</span>
                </div>
                <div class="profit-item profit-total ${profit >= 0 ? 'positive' : 'negative'}">
                    <span>Lucro/Prejuízo:</span>
                    <span>${profit >= 0 ? '+' : ''}${formatCurrency(profit)} (${profitPercentage.toFixed(1)}%)</span>
                </div>
            `;
            profitDisplay.style.display = 'block';
        } else {
            profitDisplay.style.display = 'none';
        }
    }
}

// Função para esconder display de lucro
function hideProfitDisplay() {
    const profitDisplay = document.getElementById('profit-display');
    if (profitDisplay) {
        profitDisplay.style.display = 'none';
    }
}

// Atualizar lista de itens
function updateItemsList() {
    const container = document.getElementById('added-items');
    
    if (currentBudget.items.length === 0) {
        container.innerHTML = '<p class="no-items">Nenhum item adicionado ainda</p>';
        return;
    }
    
    container.innerHTML = currentBudget.items.map(item => {
        const hasProfit = Math.abs(item.profit || 0) > 0.01;
        const profitClass = item.profit >= 0 ? 'profit-positive' : 'profit-negative';
        
        return `
            <div class="item-card">
                <button class="btn-remove" onclick="removeItem(${item.id})">
                    <i class="fas fa-times"></i>
                </button>
                <h4>${getTypeDisplayName(item.type)}</h4>
                <p><strong>Metragem:</strong> ${item.mt.toFixed(2)} MT</p>
                <p><strong>Largura:</strong> ${item.width} CM</p>
                <p><strong>Preço/MT:</strong> ${formatCurrency(item.pricePerMt)}</p>
                ${hasProfit ? `
                    <div class="item-profit-info">
                        <p><strong>Preço Padrão:</strong> ${formatCurrency(item.defaultPricePerMt)}/MT</p>
                        <p class="${profitClass}"><strong>Lucro:</strong> ${item.profit >= 0 ? '+' : ''}${formatCurrency(item.profit)}</p>
                    </div>
                ` : ''}
                <p class="item-total"><strong>Total:</strong> ${formatCurrency(item.total)}</p>
            </div>
        `;
    }).join('');
}

// Remover item
function removeItem(itemId) {
    const itemIndex = currentBudget.items.findIndex(item => item.id === itemId);
    
    if (itemIndex !== -1) {
        const item = currentBudget.items[itemIndex];
        currentBudget.total -= item.total;
        currentBudget.items.splice(itemIndex, 1);
        
        updateItemsList();
        updateBudgetTotal();
        
        if (currentBudget.items.length === 0) {
            document.getElementById('btn-finish-budget').disabled = true;
        }
        
        showMessage('Item removido com sucesso!', 'success');
    }
}

// Atualizar total do orçamento
function updateBudgetTotal() {
    const totalDisplay = document.getElementById('budget-total');
    
    // Calcular totais
    const customTotal = currentBudget.total;
    const defaultTotal = currentBudget.items.reduce((sum, item) => sum + (item.defaultTotal || 0), 0);
    const totalProfit = customTotal - defaultTotal;
    
    // Atualizar display principal
    totalDisplay.textContent = formatCurrency(customTotal);
    
    // Atualizar ou criar display de lucro total
    updateBudgetProfitDisplay(customTotal, defaultTotal, totalProfit);
}

// Função para atualizar display de lucro total do orçamento
function updateBudgetProfitDisplay(customTotal, defaultTotal, totalProfit) {
    let profitDisplay = document.getElementById('budget-profit-display');
    
    // Criar elemento se não existir
    if (!profitDisplay) {
        const budgetTotalElement = document.getElementById('budget-total');
        if (budgetTotalElement && budgetTotalElement.parentElement) {
            profitDisplay = document.createElement('div');
            profitDisplay.id = 'budget-profit-display';
            profitDisplay.className = 'budget-profit-info';
            budgetTotalElement.parentElement.appendChild(profitDisplay);
        }
    }
    
    if (profitDisplay && Math.abs(totalProfit) > 0.01) {
        const profitPercentage = defaultTotal > 0 ? ((totalProfit / defaultTotal) * 100) : 0;
        const profitClass = totalProfit >= 0 ? 'positive' : 'negative';
        
        profitDisplay.innerHTML = `
            <div class="budget-profit-header">💰 Resumo de Lucro</div>
            <div class="budget-profit-item">
                <span>Total com Preços Padrão:</span>
                <span>${formatCurrency(defaultTotal)}</span>
            </div>
            <div class="budget-profit-item">
                <span>Total com Preços Personalizados:</span>
                <span>${formatCurrency(customTotal)}</span>
            </div>
            <div class="budget-profit-total ${profitClass}">
                <span>Lucro/Prejuízo Total:</span>
                <span>${totalProfit >= 0 ? '+' : ''}${formatCurrency(totalProfit)} (${profitPercentage.toFixed(1)}%)</span>
            </div>
        `;
        profitDisplay.style.display = 'block';
    } else if (profitDisplay) {
        profitDisplay.style.display = 'none';
    }
}

// Finalizar orçamento
function finalizeBudget() {
    if (currentBudget.items.length === 0) {
        showMessage('Adicione pelo menos um item ao orçamento!', 'error');
        return;
    }
    
    // Preencher resumo final
    document.getElementById('final-client-name').textContent = currentBudget.client.name;
    document.getElementById('final-client-phone').textContent = currentBudget.client.phone;
    document.getElementById('final-client-address').textContent = currentBudget.client.address;
    document.getElementById('final-total').textContent = formatCurrency(currentBudget.total);
    
    // Adicionar display de lucro total na página final
    addFinalProfitDisplay();
    
    // Preencher lista de itens final
    const finalItemsList = document.getElementById('final-items-list');
    finalItemsList.innerHTML = currentBudget.items.map(item => `
        <div class="item-card">
            <h4>${getTypeDisplayName(item.type)}</h4>
            <p><strong>Metragem:</strong> ${item.mt.toFixed(2)} MT</p>
            <p><strong>Largura:</strong> ${item.width} CM</p>
            <p><strong>Preço/MT:</strong> ${formatCurrency(item.pricePerMt)}</p>
            <p class="item-total"><strong>Total:</strong> ${formatCurrency(item.total)}</p>
        </div>
    `).join('');
    
    // Salvar orçamento
    saveBudget();
    
    // Mostrar página final
    showPage('final-page');
}

// Função para adicionar display de lucro na página final
function addFinalProfitDisplay() {
    // Calcular totais
    const customTotal = currentBudget.total;
    const defaultTotal = currentBudget.items.reduce((sum, item) => sum + (item.defaultTotal || 0), 0);
    const totalProfit = customTotal - defaultTotal;
    
    // Encontrar o elemento total-summary
    const totalSummary = document.querySelector('.total-summary');
    
    // Remover display de lucro anterior se existir
    const existingProfitDisplay = document.getElementById('final-profit-display');
    if (existingProfitDisplay) {
        existingProfitDisplay.remove();
    }
    
    // Adicionar display de lucro se houver diferença significativa
    if (totalSummary && Math.abs(totalProfit) > 0.01) {
        const profitPercentage = defaultTotal > 0 ? ((totalProfit / defaultTotal) * 100) : 0;
        const profitClass = totalProfit >= 0 ? 'positive' : 'negative';
        
        const profitDisplay = document.createElement('div');
        profitDisplay.id = 'final-profit-display';
        profitDisplay.className = 'final-profit-info';
        
        profitDisplay.innerHTML = `
            <div class="profit-header">
                Resumo Financeiro
            </div>
            <div class="profit-details">
                <div class="profit-item">
                    <span class="label">Total com Preços Padrão:</span>
                    <span class="value">${formatCurrency(defaultTotal)}</span>
                </div>
                <div class="profit-item">
                    <span class="label">Total com Preços Personalizados:</span>
                    <span class="value">${formatCurrency(customTotal)}</span>
                </div>
            </div>
            <div class="profit-total ${profitClass}">
                <span>${totalProfit >= 0 ? 'Lucro' : 'Prejuízo'} Total: ${formatCurrency(Math.abs(totalProfit))} (${profitPercentage.toFixed(1)}%)</span>
            </div>
        `;
        
        // Inserir após o total-summary
        totalSummary.parentNode.insertBefore(profitDisplay, totalSummary.nextSibling);
    }
}

// Obter nome de exibição do tipo
function getTypeDisplayName(type) {
    const typeNames = {
        'rufo': 'Rufo',
        'rufo-recorte': 'Rufo de Recorte',
        'pingadeira-2-lados': 'Pingadeira 2 Lados',
        'pingadeira-1-lado': 'Pingadeira 1 Lado',
        'capa': 'Capa',
        'calha-coxo': 'Calha Coxo',
        'calha-beiral': 'Calha de Beiral',
        'condutor': 'Condutor',
        'comunheira': 'Comunheira',
        'contra-rufo': 'Contra Rufo',
        'gravata': 'Gravata'
    };
    
    return typeNames[type] || type;
}

// Salvar orçamento no localStorage
function saveBudget() {
    const budgets = JSON.parse(localStorage.getItem('fm-budgets') || '[]');
    
    const budgetToSave = {
        id: Date.now(),
        date: new Date().toLocaleDateString('pt-BR'),
        client: currentBudget.client,
        items: currentBudget.items,
        total: currentBudget.total
    };
    
    budgets.unshift(budgetToSave);
    
    // Manter apenas os últimos 10 orçamentos
    if (budgets.length > 10) {
        budgets.splice(10);
    }
    
    localStorage.setItem('fm-budgets', JSON.stringify(budgets));
    loadRecentBudgets();
}

// Carregar orçamentos recentes
function loadRecentBudgets() {
    const budgets = JSON.parse(localStorage.getItem('fm-budgets') || '[]');
    const container = document.getElementById('recent-list');
    
    if (budgets.length === 0) {
        container.innerHTML = '<p class="no-budgets">Nenhum orçamento criado ainda</p>';
        return;
    }
    
    container.innerHTML = budgets.slice(0, 5).map(budget => `
        <div class="item-card" onclick="viewBudget(${budget.id})">
            <h4>${budget.client.name}</h4>
            <p><strong>Data:</strong> ${budget.date}</p>
            <p><strong>Itens:</strong> ${budget.items.length}</p>
            <p class="item-total"><strong>Total:</strong> R$ ${budget.total.toFixed(2)}</p>
        </div>
    `).join('');
}

// Visualizar orçamento
function viewBudget(budgetId) {
    const budgets = JSON.parse(localStorage.getItem('fm-budgets') || '[]');
    const budget = budgets.find(b => b.id === budgetId);
    
    if (budget) {
        // Recalcular propriedades de lucro para cada item
        const updatedItems = budget.items.map(item => {
            const defaultPrice = chapaPricesDefault[item.width] || 0;
            const customPrice = getActivePrice(item.width);
            const defaultTotal = item.mt * defaultPrice;
            const profit = item.total - defaultTotal;
            
            return {
                ...item,
                defaultPricePerMt: defaultPrice,
                defaultTotal: defaultTotal,
                profit: profit
            };
        });
        
        currentBudget = {
            client: budget.client,
            items: updatedItems,
            total: budget.total
        };
        
        finalizeBudget();
    }
}

// Salvar orçamento como arquivo
function saveBudgetToFile() {
    // Calcular totais para lucro
    const customTotal = currentBudget.total;
    const defaultTotal = currentBudget.items.reduce((sum, item) => sum + (item.defaultTotal || 0), 0);
    const totalProfit = customTotal - defaultTotal;
    const hasCustomPrices = Math.abs(totalProfit) > 0.01;

    let text = `ORÇAMENTO FM

Cliente: ${currentBudget.client.name}
Telefone: ${currentBudget.client.phone}
Endereço: ${currentBudget.client.address}

ITENS:
`;
    
    // Adicionar itens com informações de lucro se houver
    text += currentBudget.items.map(item => {
        let itemText = `• ${getTypeDisplayName(item.type)}\n  ${item.mt.toFixed(2)} MT x ${item.width} CM\n  Preço/MT: ${formatCurrency(item.pricePerMt)}`;
        
        // Adicionar informações de lucro se houver preços personalizados
        if (hasCustomPrices && item.defaultPricePerMt && Math.abs(item.profit || 0) > 0.01) {
            itemText += `\n  Preço Padrão/MT: ${formatCurrency(item.defaultPricePerMt)}`;
            itemText += `\n  Lucro/Prejuízo: ${item.profit >= 0 ? '+' : ''}${formatCurrency(item.profit)}`;
        }
        
        itemText += `\n  Total: ${formatCurrency(item.total)}`;
        return itemText;
    }).join('\n\n');
    
    // Adicionar resumo financeiro se houver preços personalizados
    if (hasCustomPrices) {
        const profitPercentage = defaultTotal > 0 ? ((totalProfit / defaultTotal) * 100) : 0;
        text += `\n\nRESUMO FINANCEIRO:
Total com Preços Padrão: ${formatCurrency(defaultTotal)}
Total com Preços Personalizados: ${formatCurrency(customTotal)}
Lucro/Prejuízo Total: ${totalProfit >= 0 ? '+' : ''}${formatCurrency(totalProfit)} (${profitPercentage.toFixed(1)}%)`;
    }
    
    text += `\n\nTOTAL GERAL: ${formatCurrency(currentBudget.total)}\n\nOrçamento gerado pelo FM Orçamentos\nData: ${new Date().toLocaleDateString('pt-BR')}`;
    
    const blob = new Blob([text], { type: 'text/plain;charset=utf-8' });
    const link = document.createElement('a');
    link.href = URL.createObjectURL(blob);
    link.download = `orcamento-${currentBudget.client.name.replace(/\s+/g, '-').toLowerCase()}-${new Date().toISOString().split('T')[0]}.txt`;
    link.click();
    
    showMessage('Orçamento salvo com sucesso!', 'success');
}

// Aplicar máscara de telefone
function applyPhoneMask(e) {
    let value = e.target.value.replace(/\D/g, '');
    
    if (value.length <= 11) {
        value = value.replace(/(\d{2})(\d)/, '($1) $2');
        value = value.replace(/(\d{4,5})(\d{4})$/, '$1-$2');
    }
    
    e.target.value = value;
}

// Mostrar mensagem
function showMessage(message, type) {
    // Remover mensagens existentes
    const existingMessages = document.querySelectorAll('.success-message, .error-message');
    existingMessages.forEach(msg => msg.remove());
    
    const messageDiv = document.createElement('div');
    messageDiv.className = type === 'success' ? 'success-message' : 'error-message';
    messageDiv.textContent = message;
    
    // Adicionar à página ativa
    const activePage = document.querySelector('.page.active .main-content');
    if (activePage) {
        activePage.insertBefore(messageDiv, activePage.firstChild);
        
        // Remover após 3 segundos
        setTimeout(() => {
            messageDiv.remove();
        }, 3000);
    }
}

// Função para atualizar preços personalizados
function updateCustomPrices(newPrices) {
    Object.assign(customChapaPrices, newPrices);
    
    // Atualizar opções de largura
    populateWidthOptions();
    
    // Atualizar tabela personalizada se estiver visível
    if (document.getElementById('custom-table-body')) {
        populateCustomTable();
    }
    
    // Atualizar cálculo
    updateCalculation();
    
    showMessage('Preços personalizados atualizados com sucesso!', 'success');
}

// Função para atualizar as opções de largura quando preços mudarem
function refreshWidthOptions() {
    const select = document.getElementById('larguraChapa');
    if (!select) return;
    
    const currentValue = select.value;
    populateWidthOptions();
    
    // Restaurar valor selecionado se ainda existir
    if (getActivePrice(currentValue)) {
        select.value = currentValue;
    }
}

// Função para exportar dados (para backup)
function exportData() {
    const data = {
        budgets: JSON.parse(localStorage.getItem('fm-budgets') || '[]'),
        prices: chapaPrices
    };
    
    const dataStr = JSON.stringify(data, null, 2);
    const dataBlob = new Blob([dataStr], {type: 'application/json'});
    
    const link = document.createElement('a');
    link.href = URL.createObjectURL(dataBlob);
    link.download = `fm-orcamentos-backup-${new Date().toISOString().split('T')[0]}.json`;
    link.click();
}

// Função para importar dados (para restaurar backup)
function importData(file) {
    const reader = new FileReader();
    reader.onload = function(e) {
        try {
            const data = JSON.parse(e.target.result);
            
            if (data.budgets) {
                localStorage.setItem('fm-budgets', JSON.stringify(data.budgets));
                loadRecentBudgets();
            }
            
            if (data.prices) {
                updateChapaPrices(data.prices);
            }
            
            showMessage('Dados importados com sucesso!', 'success');
        } catch (error) {
            showMessage('Erro ao importar dados. Verifique o arquivo.', 'error');
        }
    };
    reader.readAsText(file);
}

// Adicionar suporte a PWA (Progressive Web App)
if ('serviceWorker' in navigator) {
    window.addEventListener('load', () => {
        navigator.serviceWorker.register('/sw.js')
            .then(registration => {
                console.log('SW registered: ', registration);
            })
            .catch(registrationError => {
                console.log('SW registration failed: ', registrationError);
            });
    });
}

// Funcionalidade do HUD Inferior
function initializeBottomHUD() {
    const hudTabs = document.querySelectorAll('.hud-tab');
    
    hudTabs.forEach(tab => {
        tab.addEventListener('click', function() {
            const tabType = this.getAttribute('data-tab');
            handleHUDTabClick(tabType, this);
        });
    });
}

function handleHUDTabClick(tabType, clickedTab) {
    // Remove active class from all tabs
    document.querySelectorAll('.hud-tab').forEach(tab => {
        tab.classList.remove('active');
    });
    
    // Add active class to clicked tab
    clickedTab.classList.add('active');
    
    // Handle tab functionality
    switch(tabType) {
        case 'recent':
            showPage('home-page');
            break;
        case 'create':
            resetCurrentBudget();
            showPage('client-page');
            break;
        case 'tables':
            showTablesPage();
            break;
    }
}

function showTablesPage() {
    // Criar página de tabelas se não existir
    let tablesPage = document.getElementById('tables-page');
    if (!tablesPage) {
        createTablesPage();
    }
    showPage('tables-page');
}

function createTablesPage() {
    const appContainer = document.querySelector('.app-container');
    
    const tablesPageHTML = `
        <div id="tables-page" class="page">
            <header class="header">
                <h1><i class="fas fa-table"></i> Tabelas de Preços</h1>
                <p>Gerencie as tabelas padrão e personalizada</p>
            </header>
            
            <main class="main-content">
                <div class="tables-container">
                    <!-- Tabela Padrão (Não Editável) -->
                    <div class="form-container">
                        <h3><i class="fas fa-lock"></i> Tabela Padrão (Não Editável)</h3>
                        <div class="price-table">
                            <div class="table-header">
                                <span>Largura (CM)</span>
                                <span>Preço (R$)</span>
                            </div>
                            <div id="price-table-body" class="table-body">
                                <!-- Preços padrão serão inseridos aqui -->
                            </div>
                        </div>
                    </div>
                    
                    <!-- Tabela Personalizada (Editável) -->
                    <div class="form-container">
                        <h3><i class="fas fa-edit"></i> Tabela Personalizada (Editável)</h3>
                        <div class="custom-table-controls">
                            <button id="btn-reset-custom-table" class="btn-secondary">
                                <i class="fas fa-undo"></i>
                                Resetar para Padrão
                            </button>
                            <button id="btn-save-custom-table" class="btn-primary">
                                <i class="fas fa-save"></i>
                                Salvar Alterações
                            </button>
                        </div>
                        <div class="price-table custom-table">
                            <div class="table-header">
                                <span>Largura (CM)</span>
                                <span>Preço Personalizado (R$)</span>
                                <span>Ações</span>
                            </div>
                            <div id="custom-table-body" class="table-body">
                                <!-- Preços personalizados serão inseridos aqui -->
                            </div>
                        </div>
                    </div>
                </div>
            </main>
        </div>
    `;
    
    appContainer.insertAdjacentHTML('beforeend', tablesPageHTML);
    populatePriceTable();
    populateCustomTable();
    setupCustomTableEventListeners();
}

function populatePriceTable() {
    const tableBody = document.getElementById('price-table-body');
    if (!tableBody) return;
    
    let tableHTML = '';
    
    Object.entries(chapaPricesDefault).forEach(([width, price]) => {
        tableHTML += `
            <div class="table-row">
                <span>${width} cm</span>
                <span>R$ ${price.toFixed(2)}</span>
            </div>
        `;
    });
    
    tableBody.innerHTML = tableHTML;
}

// Função para popular a tabela personalizada
function populateCustomTable() {
    const tableBody = document.getElementById('custom-table-body');
    if (!tableBody) return;
    
    let tableHTML = '';
    
    Object.entries(chapaPricesDefault).forEach(([width, defaultPrice]) => {
        const customPrice = customChapaPrices[width] || defaultPrice;
        const isCustom = customChapaPrices[width] !== undefined;
        
        tableHTML += `
            <div class="table-row custom-row" data-width="${width}">
                <span class="width-display">${width} cm</span>
                <div class="price-input-container">
                    <input type="number" 
                           class="price-input" 
                           data-width="${width}"
                           value="${customPrice.toFixed(2)}" 
                           step="0.01" 
                           min="0">
                    <span class="price-currency">R$</span>
                </div>
                <div class="row-actions">
                    <button class="btn-reset-price ${!isCustom ? 'disabled' : ''}" 
                            data-width="${width}" 
                            title="Resetar para preço padrão">
                        <i class="fas fa-undo"></i>
                    </button>
                    <span class="default-price-info">Padrão: R$ ${defaultPrice.toFixed(2)}</span>
                </div>
            </div>
        `;
    });
    
    tableBody.innerHTML = tableHTML;
}

// Configurar event listeners para a tabela personalizada
function setupCustomTableEventListeners() {
    // Event listeners para inputs de preço
    document.addEventListener('input', function(e) {
        if (e.target.classList.contains('price-input')) {
            const width = e.target.dataset.width;
            const value = parseFloat(e.target.value) || 0;
            const defaultPrice = chapaPricesDefault[width];
            
            // Atualizar preço personalizado
            if (value !== defaultPrice) {
                customChapaPrices[width] = value;
            } else {
                delete customChapaPrices[width];
            }
            
            // Atualizar botão de reset
            const resetBtn = document.querySelector(`[data-width="${width}"].btn-reset-price`);
            if (resetBtn) {
                resetBtn.classList.toggle('disabled', customChapaPrices[width] === undefined);
            }
            
            // Atualizar opções de largura e cálculo
            refreshWidthOptions();
            updateCalculation();
        }
    });
    
    // Event listeners para botões de reset individual
    document.addEventListener('click', function(e) {
        if (e.target.closest('.btn-reset-price')) {
            const width = e.target.closest('.btn-reset-price').dataset.width;
            const defaultPrice = chapaPricesDefault[width];
            
            // Resetar para preço padrão
            delete customChapaPrices[width];
            
            // Atualizar input
            const input = document.querySelector(`input[data-width="${width}"]`);
            if (input) {
                input.value = defaultPrice.toFixed(2);
            }
            
            // Atualizar botão
            e.target.closest('.btn-reset-price').classList.add('disabled');
            
            // Atualizar opções de largura e cálculo
            refreshWidthOptions();
            updateCalculation();
        }
        
        // Botão para resetar toda a tabela
        if (e.target.id === 'btn-reset-custom-table' || e.target.closest('#btn-reset-custom-table')) {
            resetCustomTable();
        }
        
        // Botão para salvar alterações
        if (e.target.id === 'btn-save-custom-table' || e.target.closest('#btn-save-custom-table')) {
            saveCustomTable();
        }
    });
}

// Função para resetar toda a tabela personalizada
function resetCustomTable() {
    customChapaPrices = {};
    populateCustomTable();
    refreshWidthOptions();
    updateCalculation();
    showMessage('Tabela personalizada resetada para valores padrão!', 'success');
}

// Função para salvar tabela personalizada no localStorage
function saveCustomTable() {
    try {
        localStorage.setItem('customChapaPrices', JSON.stringify(customChapaPrices));
        showMessage('Tabela personalizada salva com sucesso!', 'success');
    } catch (error) {
        showMessage('Erro ao salvar tabela personalizada!', 'error');
    }
}

// Função para carregar tabela personalizada do localStorage
function loadCustomTable() {
    try {
        const saved = localStorage.getItem('customChapaPrices');
        if (saved) {
            customChapaPrices = JSON.parse(saved);
        }
    } catch (error) {
        console.log('Erro ao carregar tabela personalizada:', error);
        customChapaPrices = {};
    }
}



// Atualizar aba ativa baseada na página atual
function updateActiveHUDTab(pageId) {
    const hudTabs = document.querySelectorAll('.hud-tab');
    
    hudTabs.forEach(tab => {
        tab.classList.remove('active');
    });
    
    let activeTab;
    switch(pageId) {
        case 'home-page':
            activeTab = document.getElementById('tab-recent');
            break;
        case 'client-page':
        case 'items-page':
        case 'budget-page':
            activeTab = document.getElementById('tab-create');
            break;
        case 'tables-page':
            activeTab = document.getElementById('tab-tables');
            break;
    }
    
    if (activeTab) {
        activeTab.classList.add('active');
    }
}