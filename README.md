<div align="center">

# Backed USD One `bUSD1`

Dışsal teminatlı, aşırı teminatlandırılmış, yönetişimsiz ve ABD dolarına (USD) sabitlenmiş merkeziyetsiz bir stablecoin.

`Solidity` · `Foundry` · `OpenZeppelin` · `Chainlink Data Feeds`

</div>

<details open>
<summary>🇬🇧 English</summary>

## Overview

**Backed USD One (`bUSD1`)** is a decentralized, crypto-collateralized stablecoin protocol engineered to maintain a `1.00 USD` peg through algorithmic minting, burning, and permissionless liquidations.

Users lock exogenous crypto collateral (`WETH` and `WBTC`) inside `BUSD1Engine` and mint `bUSD1` against their deposited value. The protocol enforces a strict `200%` overcollateralization requirement (`50%` liquidation threshold) and operates without governance intervention, admin overrides, or stability fees.

## System Architecture

| Component | Path | Responsibility |
| :--- | :--- | :--- |
| **`BUSD1`** | `src/BUSD1.sol` | Minimal burnable ERC-20 token (`"Backed USD One"`, `"bUSD1"`) whose mint and burn authority is exclusively owned by `BUSD1Engine`. |
| **`BUSD1Engine`** | `src/BUSD1Engine.sol` | Core accounting, collateral custody, health factor enforcement, debt issuance, redemption, and liquidation engine. |
| **`BUSD1OracleLib`** | `src/libraries/BUSD1OracleLib.sol` | Staleness guard wrapping Chainlink `AggregatorV3Interface` feeds; reverts state-changing operations if price data goes stale. |

## Core Mechanics & Parameters

| Parameter | Value | Description |
| :--- | :--- | :--- |
| **Target Peg** | `1.00 USD` | Relative dollar peg tracked via Chainlink USD price feeds. |
| **Accepted Collateral** | `WETH`, `WBTC` | Exogenous crypto assets with independent market value. |
| **Liquidation Threshold** | `50%` | Positions require at least `200%` collateralization to remain healthy. |
| **Minimum Health Factor** | `1.0` (`1e18`) | Accounts falling below `1e18` become eligible for liquidation. |
| **Liquidation Bonus** | `10%` | Discounted collateral incentive awarded to liquidators covering bad debt. |
| **Oracle Heartbeat Timeout** | `3 hours` | Maximum permitted delay since the last Chainlink round update. |

## How It Works

1. **Deposit Collateral:** Users deposit approved ERC-20 collateral (`WETH` or `WBTC`) into `BUSD1Engine`.
2. **Mint `bUSD1`:** Against their USD-denominated collateral balance, users mint `bUSD1` as long as their resulting Health Factor stays at or above `1.0` (`1e18`).
3. **Burn & Redeem:** Users repay debt by burning `bUSD1` and withdraw underlying collateral whenever the remaining position stays overcollateralized.
4. **Liquidate Undercollateralized Positions:** If collateral prices fall and push an account's Health Factor below `1.0`, any liquidator can burn `bUSD1` to cover part or all of the debt and claim the equivalent collateral value plus a `10%` bonus.
5. **Oracle Staleness Protection:** Every USD valuation passes through `BUSD1OracleLib`, halting mints, redemptions, and liquidations automatically if a Chainlink price feed stalls past its timeout window.

## Core Invariants

- **Protocol Solvency:** The aggregate USD value of locked `WETH` and `WBTC` collateral in `BUSD1Engine` always exceeds or equals the total circulating supply of `bUSD1`.
- **Non-Reverting Read Paths:** View and getter functions remain callable across valid protocol states.

## Quickstart

```bash
# Build contracts
forge build

# Run unit and stateful invariant test suites
forge test

# Inspect gas usage
forge test --gas-report

# Deploy using Foundry scripts
forge script script/DeployBUSD1.s.sol
```

## Project Layout

```text
busd1/
├── src/
│   ├── BUSD1.sol
│   ├── BUSD1Engine.sol
│   └── libraries/
│       └── BUSD1OracleLib.sol
├── script/
│   ├── DeployBUSD1.s.sol
│   └── HelperConfig.s.sol
└── test/
    ├── mocks/
    │   └── MockV3Aggregator.sol
    ├── unit/
    │   └── BUSD1EngineTest.t.sol
    └── fuzz/
        ├── BUSD1Invariants.t.sol
        └── BUSD1Handler.t.sol
```

## Technology Stack

Solidity (`^0.8.39`) · Foundry · OpenZeppelin Contracts · Chainlink Data Feeds

</details>

<details>
<summary>🇹🇷 Türkçe</summary>

## Proje Hakkında

**Backed USD One (`bUSD1`)**, algoritmik basım, yakım ve herkese açık likidasyon mekanizmalarıyla `1.00 USD` sabitliğini korumayı hedefleyen, dışsal ve aşırı teminatlı merkeziyetsiz bir stablecoin protokolüdür.

Kullanıcılar dışsal kripto teminatlarını (`WETH` ve `WBTC`) `BUSD1Engine` kontratına kilitleyerek karşılığında `bUSD1` basar. Protokol `%200` aşırı teminat kuralını (`%50` likidasyon eşiği) zorunlu kılar; yönetişim oylaması, yönetici müdahalesi veya istikrar ücreti olmadan tamamen kod kurallarıyla çalışır.

## Sistem Mimarisi

| Bileşen | Dosya Yolu | Sorumluluk |
| :--- | :--- | :--- |
| **`BUSD1`** | `src/BUSD1.sol` | Basım ve yakım yetkisi yalnızca `BUSD1Engine` kontratına ait olan sade ERC-20 token kontratı (`"Backed USD One"`, `"bUSD1"`). |
| **`BUSD1Engine`** | `src/BUSD1Engine.sol` | Teminat saklama, muhasebe, sağlık faktörü (*Health Factor*) kontrolü, borç basımı, teminat çekimi ve likidasyon motoru. |
| **`BUSD1OracleLib`** | `src/libraries/BUSD1OracleLib.sol` | Chainlink `AggregatorV3Interface` fiyat akışlarında bayat veri (*stale price*) kontrolü yapan koruma kütüphanesi. |

## Temel Parametreler

| Parametre | Değer | Açıklama |
| :--- | :--- | :--- |
| **Hedef Sabitlik** | `1.00 USD` | Chainlink USD fiyat akışlarıyla takip edilen dolar değeri. |
| **Kabul Edilen Teminatlar** | `WETH`, `WBTC` | Bağımsız piyasa değerine sahip dışsal kripto varlıklar. |
| **Likidasyon Eşiği** | `%50` | Pozisyonların sağlıklı kalması için gereken minimum `%200` teminat oranı. |
| **Minimum Sağlık Faktörü** | `1.0` (`1e18`) | `1e18` altına düşen hesaplar likidasyona açılır. |
| **Likidasyon Bonusu** | `%10` | Riskli borcu kapatan likidatöre verilen indirimli teminat ödülü. |
| **Oracle Zaman Aşımı** | `3 saat` | Son Chainlink fiyat güncellemesinden itibaren izin verilen azami süre. |

## Nasıl Çalışır?

1. **Teminat Yatırma:** Kullanıcılar onaylı ERC-20 teminat varlıklarını (`WETH` veya `WBTC`) `BUSD1Engine` kontratına yatırır.
2. **`bUSD1` Basımı:** Yatırılan teminatın USD değeri karşılığında, işlem sonrası Sağlık Faktörü `1.0` (`1e18`) ve üzerinde kaldığı sürece `bUSD1` basılır.
3. **Yakım ve Teminat Çekimi:** Kullanıcılar `bUSD1` yakarak borçlarını kapatır ve kalan pozisyon aşırı teminatlı olduğu sürece teminatlarını geri çeker.
4. **Likidasyon:** Teminat fiyatlarındaki düşüş nedeniyle bir hesabın Sağlık Faktörü `1.0` altına inerse, herhangi bir likidatör `bUSD1` yakarak borcun bir kısmını veya tamamını kapatır ve karşılığındaki teminatı `%10` bonusla alır.
5. **Bayat Fiyat Koruması:** Tüm USD değerlemeleri `BUSD1OracleLib` üzerinden geçer; bir Chainlink fiyat akışı belirlenen süreyi aşarsa basım, çekim ve likidasyon işlemleri otomatik olarak durdurulur.

## Temel Değişmezler (Invariants)

- **Protokol Ödeme Gücü:** `BUSD1Engine` içinde kilitli `WETH` ve `WBTC` teminatlarının toplam USD değeri, dolaşımdaki toplam `bUSD1` arzına her zaman eşit veya ondan büyüktür.
- **Kesintisiz Okuma Fonksiyonları:** Protokolün geçerli durumlarında tüm görüntüleme (*getter*) fonksiyonları hata vermeden çalışır.

## Hızlı Başlangıç

```bash
# Kontratları derle
forge build

# Birim ve invariant fuzz testlerini çalıştır
forge test

# Gas tüketim raporunu görüntüle
forge test --gas-report

# Foundry script'i ile dağıtım yap
forge script script/DeployBUSD1.s.sol
```

## Proje Dizin Yapısı

```text
busd1/
├── src/
│   ├── BUSD1.sol
│   ├── BUSD1Engine.sol
│   └── libraries/
│       └── BUSD1OracleLib.sol
├── script/
│   ├── DeployBUSD1.s.sol
│   └── HelperConfig.s.sol
└── test/
    ├── mocks/
    │   └── MockV3Aggregator.sol
    ├── unit/
    │   └── BUSD1EngineTest.t.sol
    └── fuzz/
        ├── BUSD1Invariants.t.sol
        └── BUSD1Handler.t.sol
```

## Teknoloji Yığını

Solidity `^0.8.39` · Foundry · OpenZeppelin Contracts · Chainlink Data Feeds

</details>
