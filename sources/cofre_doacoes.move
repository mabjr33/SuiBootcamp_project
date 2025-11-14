module cofre_doacoes::cofre_doacoes {

    use std::string::{Self, String};

    use sui::sui::SUI;
    use sui::coin::{Self as coin, Coin};
    use sui::balance::{Self as balance, Balance};
    use sui::clock::{Self as clock, Clock};
    use sui::event;
    use sui::object::{Self as object, UID, ID};
    use sui::tx_context::{Self as tx_context, TxContext};
    use sui::transfer;

    const STATUS_ATIVA: u8 = 0;
    const STATUS_CONCLUIDA: u8 = 1;
    const STATUS_EXPIRADA: u8 = 2;

    const E_DEADLINE_INVALIDO: u64 = 1;
    const E_CAMPANHA_ENCERRADA: u64 = 2;
    const E_NAO_ORGANIZADOR: u64 = 3;
    const E_NAO_PODE_SACAR: u64 = 4;

    public struct Campanha has key, store {
        id: UID,
        organizador: address,
        titulo: String,
        descricao: String,
        meta_sui: u64,          // em mist ou em SUI, você decide no frontend
        fundos: Balance<SUI>,   // total arrecadado
        deadline_ms: u64,       // timestamp em milissegundos
        status: u8,
        numero_doadores: u64,
    }

    public struct CampanhaCriada has copy, drop, store {
        campanha_id: ID,
        organizador: address,
        meta_sui: u64,
        deadline_ms: u64,
    }

    public struct DoacaoRecebida has copy, drop, store {
        campanha_id: ID,
        doador: address,
        valor: u64,
        total_apos: u64,
    }

    public struct CampanhaEncerrada has copy, drop, store {
        campanha_id: ID,
        motivo_status: u8, 
        total_final: u64,
    }

    public entry fun criar_campanha(
        titulo: String,
        descricao: String,
        meta_sui: u64,
        deadline_ms: u64,
        relogio: &Clock,
        ctx: &mut TxContext,
    ) {
        let agora = clock::timestamp_ms(relogio);
        assert!(deadline_ms > agora, E_DEADLINE_INVALIDO);
        assert!(meta_sui > 0, E_DEADLINE_INVALIDO);

        let organizador = tx_context::sender(ctx);

        let campanha = Campanha {
            id: object::new(ctx),
            organizador,
            titulo,
            descricao,
            meta_sui,
            fundos: balance::zero<SUI>(),
            deadline_ms,
            status: STATUS_ATIVA,
            numero_doadores: 0,
        };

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

    public entry fun doar(
        campanha: &mut Campanha,
        relogio: &Clock,
        pagamento: Coin<SUI>,
        ctx: &mut TxContext,
    ) {
        // Atualiza status conforme prazo
        atualiza_status(campanha, relogio);

        // Não aceita doação se campanha já estiver encerrada
        assert!(campanha.status == STATUS_ATIVA, E_CAMPANHA_ENCERRADA);

        let doador = tx_context::sender(ctx);
        let valor = coin::value(&pagamento);

        // Converte o Coin em Balance e junta no fundos
        let bal_pagamento = coin::into_balance(pagamento);
        balance::join<SUI>(&mut campanha.fundos, bal_pagamento);

        // Atualiza contagem de doadores
        campanha.numero_doadores = campanha.numero_doadores + 1;

        let total = balance::value<SUI>(&campanha.fundos);
        let campanha_id = object::id(campanha);

        event::emit(DoacaoRecebida {
            campanha_id,
            doador,
            valor,
            total_apos: total,
        });

        if (total >= campanha.meta_sui) {
            campanha.status = STATUS_CONCLUIDA;
        }
    }

    public entry fun sacar(
        campanha: &mut Campanha,
        relogio: &Clock,
        ctx: &mut TxContext,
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

        transfer::transfer(coin_total, sender);

        let campanha_id = object::id(campanha);

        event::emit(CampanhaEncerrada {
            campanha_id,
            motivo_status: status,
            total_final: total,
        });
    }

    fun atualiza_status(campanha: &mut Campanha, relogio: &Clock) {
        if (campanha.status != STATUS_ATIVA) {
            return;
        };

        let agora = clock::timestamp_ms(relogio);
        if (agora > campanha.deadline_ms) {
            campanha.status = STATUS_EXPIRADA;
        }
    }
}



