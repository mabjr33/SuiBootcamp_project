#[test_only]
module cofre_doacoes::cofre_doacoes_tests {

    use std::string;

    use sui::clock;
    use sui::sui::SUI;
    use sui::coin;
    use sui::tx_context;

    use cofre_doacoes::cofre_doacoes;

    /// Testa criação de campanha e doações até bater a meta
    #[test]
    fun criar_e_doar_ate_meta(): (cofre_doacoes::Campanha, clock::Clock) {
        let mut ctx = tx_context::dummy();
        let mut relogio = clock::create_for_testing(&mut ctx);

        // tempo inicial qualquer
        clock::set_for_testing(&mut relogio, 1_000);

        let organizador: address = @0x1;

        let mut camp = cofre_doacoes::criar_campanha_test(
            organizador,
            string::utf8(b"Campanha teste"),
            string::utf8(b"Descricao"),
            1_000,   // meta
            10_000,  // deadline no futuro
            &relogio,
            &mut ctx
        );

        // campanha começa ativa
        assert!(
            cofre_doacoes::get_status(&camp) == cofre_doacoes::status_ativa(),
            0
        );

        // primeira doação de 600
        let pagamento1 = coin::mint_for_testing<SUI>(600, &mut ctx);
        cofre_doacoes::doar(&mut camp, &relogio, pagamento1, &mut ctx);

        // segunda doação de 600
        let pagamento2 = coin::mint_for_testing<SUI>(600, &mut ctx);
        cofre_doacoes::doar(&mut camp, &relogio, pagamento2, &mut ctx);

        let total = cofre_doacoes::get_fundos(&camp);

        // 600 + 600 = 1_200
        assert!(total == 1_200, 1);

        // meta era 1_000, então deve estar concluída
        assert!(
            cofre_doacoes::get_status(&camp) == cofre_doacoes::status_concluida(),
            2
        );

        // retorna os recursos para não "morrerem" no fim da função
        (camp, relogio)
    }

    /// Testa se a campanha passa para expirada depois do prazo
    #[test]
    fun expira_depois_do_deadline(): (cofre_doacoes::Campanha, clock::Clock) {
        let mut ctx = tx_context::dummy();
        let mut relogio = clock::create_for_testing(&mut ctx);

        clock::set_for_testing(&mut relogio, 1_000);

        let organizador: address = @0x1;

        let mut camp = cofre_doacoes::criar_campanha_test(
            organizador,
            string::utf8(b"Campanha que vai expirar"),
            string::utf8(b"Descricao"),
            1_000,
            2_000,   // deadline perto
            &relogio,
            &mut ctx
        );

        // avança o tempo além do deadline
        clock::set_for_testing(&mut relogio, 5_000);

        cofre_doacoes::atualiza_status_test(&mut camp, &relogio);

        assert!(
            cofre_doacoes::get_status(&camp) == cofre_doacoes::status_expirada(),
            0
        );

        (camp, relogio)
    }
}




