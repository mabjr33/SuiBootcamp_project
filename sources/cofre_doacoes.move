module cofre_doacoes::cofre_doacoes {

    use std::string::String;

    use sui::sui::SUI;
    use sui::coin::{Self as coin, Coin};
    use sui::balance::{Self as balance, Balance};
    use sui::clock::{Self as clock, Clock};
    use sui::event;
    use sui::object;
    use sui::tx_context;
    use sui::transfer;

    // Constantes internas do módulo
    const STATUS_ATIVA: u8 = 0;
    const STATUS_CONCLUIDA: u8 = 1;
    const STATUS_EXPIRADA: u8 = 2;

    const E_DEADLINE_INVALIDO: u64 = 1;
    const E_CAMPANHA_ENCERRADA: u64 = 2;
    const E_NAO_ORGANIZADOR: u64 = 3;
    const E_NAO_PODE_SACAR: u64 = 4;

    public struct Campanha has key, store {
        id: object::UID,
        organizador: address,
        titulo: String,
        descricao: String,
        meta_sui: u64,          
        fundos: Balance<SUI>,
        deadline_ms: u64,       
        status: u8,
        numero_doadores: u64,
    }

    /// Evento emitido quando uma campanha é criada
    public struct CampanhaCriada has copy, drop, store {
        campanha_id: object::ID,
        organizador: address,
        meta_sui: u64,
        deadline_ms: u64,
    }

    /// Evento de cada doação, para transparência
    public struct DoacaoRecebida has copy, drop, store {
        campanha_id: object::ID,
        doador: address,
        valor: u64,
        total_apos: u64,
    }

    /// Evento quando a campanha é encerrada e os valores são liberados
    public struct CampanhaEncerrada has copy, drop, store {
        campanha_id: object::ID,
        motivo_status: u8,   // 1 concluída, 2 expirada
        total_final: u64,
    }

    /// Função interna usada tanto pela função pública quanto pelos testes
    fun nova_campanha(
        organizador: address,
        titulo: String,
        descricao: String,
        meta_sui: u64,
        deadline_ms: u64,
        relogio: &Clock,
        ctx: &mut tx_context::TxContext,
    ): Campanha {
        let agora = clock::timestamp_ms(relogio);
        assert!(deadline_ms > agora, E_DEADLINE_INVALIDO);
        assert!(meta_sui > 0, E_DEADLINE_INVALIDO);

        Campanha {
            id: object::new(ctx),
            organizador,
            titulo,
            descricao,
            meta_sui,
            fundos: balance::zero<SUI>(),
            deadline_ms,
            status: STATUS_ATIVA,
            numero_doadores: 0,
        }
    }

    /// Cria uma nova campanha e a transforma em objeto compartilhado
    public fun criar_campanha(
        titulo: String,
        descricao: String,
        meta_sui: u64,
        deadline_ms: u64,
        relogio: &Clock,
        ctx: &mut tx_context::TxContext,
    ) {
        let organizador = tx_context::sender(ctx);

        let campanha = nova_campanha(
            organizador,
            titulo,
            descricao,
            meta_sui,
            deadline_ms,
            relogio,
            ctx,
        );

        let campanha_id = object::id(&campanha);

        event::emit(CampanhaCriada {
            campanha_id,
            organizador,
            meta_sui,
            deadline_ms,
        });

        // Compartilha a campanha para que qualquer pessoa possa doar
        transfer::share_object(campanha);
    }

    /// Versão de criação só para testes
    #[test_only]
    public fun criar_campanha_test(
        organizador: address,
        titulo: String,
        descricao: String,
        meta_sui: u64,
        deadline_ms: u64,
        relogio: &Clock,
        ctx: &mut tx_context::TxContext,
    ): Campanha {
        nova_campanha(
            organizador,
            titulo,
            descricao,
            meta_sui,
            deadline_ms,
            relogio,
            ctx,
        )
    }

    public fun doar(
        campanha: &mut Campanha,
        relogio: &Clock,
        pagamento: Coin<SUI>,
        ctx: &mut tx_context::TxContext,
    ) {
        // Atualiza status conforme prazo
        atualiza_status(campanha, relogio);

        // Não aceita doação se campanha já estiver encerrada
        assert!(campanha.status == STATUS_ATIVA, E_CAMPANHA_ENCERRADA);

        let doador = tx_context::sender(ctx);
        let valor = coin::value(&pagamento);

        // Converte o Coin em Balance e junta nos fundos
        let bal_pagamento = coin::into_balance(pagamento);
        balance::join<SUI>(&mut campanha.fundos, bal_pagamento);

        // Atualiza contagem de doadores
        campanha.numero_doadores = campanha.numero_doadores + 1;

        let total = balance::value<SUI>(&campanha.fundos);
        let campanha_id = object::id(campanha);

        // Emite evento de transparência
        event::emit(DoacaoRecebida {
            campanha_id,
            doador,
            valor,
            total_apos: total,
        });

        // Se meta atingida ou ultrapassada, marca como concluída
        if (total >= campanha.meta_sui) {
            campanha.status = STATUS_CONCLUIDA;
        }
    }

    public fun sacar(
        campanha: &mut Campanha,
        relogio: &Clock,
        ctx: &mut tx_context::TxContext,
    ) {
        let sender = tx_context::sender(ctx);

        // Apenas o organizador pode sacar
        assert!(sender == campanha.organizador, E_NAO_ORGANIZADOR);

        // Atualiza status antes de permitir saque
        atualiza_status(campanha, relogio);

        let status = campanha.status;
        assert!(
            status == STATUS_CONCLUIDA || status == STATUS_EXPIRADA,
            E_NAO_PODE_SACAR
        );

        let total = balance::value<SUI>(&campanha.fundos);

        // Retira todo o Balance e transforma em Coin para envio
        let bal_total = balance::withdraw_all<SUI>(&mut campanha.fundos);
        let coin_total = coin::from_balance<SUI>(bal_total, ctx);

        // Envia o Coin para o organizador
        transfer::public_transfer(coin_total, sender);

        let campanha_id = object::id(campanha);

        event::emit(CampanhaEncerrada {
            campanha_id,
            motivo_status: status,
            total_final: total,
        });
    }

    /// Função auxiliar que atualiza o status para expirada se passou do prazo
    fun atualiza_status(campanha: &mut Campanha, relogio: &Clock) {
        if (campanha.status != STATUS_ATIVA) {
            return
        };

        let agora = clock::timestamp_ms(relogio);
        if (agora > campanha.deadline_ms) {
            campanha.status = STATUS_EXPIRADA;
        }
    }

    /// Versão só para testes
    #[test_only]
    public fun atualiza_status_test(campanha: &mut Campanha, relogio: &Clock) {
        atualiza_status(campanha, relogio)
    }

    /// Getters de status só para os testes
    #[test_only]
    public fun status_ativa(): u8 { STATUS_ATIVA }

    #[test_only]
    public fun status_concluida(): u8 { STATUS_CONCLUIDA }

    #[test_only]
    public fun status_expirada(): u8 { STATUS_EXPIRADA }

    /// Getter de status da campanha (para testes)
    #[test_only]
    public fun get_status(camp: &Campanha): u8 {
        camp.status
    }

    /// Getter do total de fundos (para testes)
    #[test_only]
    public fun get_fundos(camp: &Campanha): u64 {
        balance::value<SUI>(&camp.fundos)
    }
}


