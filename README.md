# Cofre de Doações em Sui

Um contrato inteligente escrito em Move para a blockchain Sui, criado para o bootcamp da Sui Foundation.

## Visão Geral

O Cofre de Doações em Sui é um contrato que permite criar campanhas de doação on chain, receber contribuições em SUI e controlar o saque dos valores apenas pelo organizador, com transparência por meio de eventos registrados na rede.

## Funcionalidades

- Criar campanhas de doação com título, descrição, meta em SUI e prazo
- Receber doações em SUI em um objeto de campanha compartilhado
- Registrar eventos on chain para criação, doações e encerramento das campanhas
- Permitir que apenas o organizador saque os fundos quando a campanha for concluída ou expirar

## Começando

### Pré-requisitos

- Sui CLI instalado
- Ferramentas Move configuradas

### Construindo

    sui move build

### Testando

    sui move test

### Publicando

Para publicar na rede Sui escolhida (testnet ou mainnet):

    sui client publish --gas-budget 100000000

## Autor

Marcelo Andrade Barbosa Junior

## Licença

Este projeto é de código aberto.

