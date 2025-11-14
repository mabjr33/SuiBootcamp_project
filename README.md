# Cofre de Doações em Sui
Aplicação criada para o bootcamp da Sui Foundation.

## Visão geral
Este projeto implementa um contrato em Move na Sui que permite:

• Criar campanhas de doação com título, descrição, meta em SUI e prazo
• Receber doações em SUI em um objeto de campanha compartilhado
• Manter transparência por meio de eventos on chain
• Permitir que apenas o organizador saque os valores quando a campanha for concluída ou expirar

## Estrutura
• `Move.toml` configuração do pacote
• `sources/cofre_doacoes.move` módulo principal com o contrato
• `tests` testes em Move (a serem adicionados)

## Próximos passos
• Adicionar testes em Move para as funções principais
• Construir um frontend simples para listar campanhas e enviar doações
• Documentar o fluxo de uso com exemplos de chamada via Sui CLI ou SDK
