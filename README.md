# Onchain Gold (sGOLD) - Synthetic Gold Token

A decentralized synthetic asset protocol built on Stacks blockchain that provides exposure to gold without requiring physical storage. Users can mint synthetic gold (sGOLD) tokens by depositing STX as collateral, creating a trustless way to gain gold price exposure.

## 🌟 Features

- **Synthetic Gold Exposure**: Mint sGOLD tokens that track gold prices without owning physical gold
- **STX Collateralization**: Use STX tokens as collateral to mint synthetic gold
- **Over-collateralized System**: Maintains 150% minimum collateral ratio for system stability
- **Oracle Price Feeds**: Real-time gold and STX price updates through authorized oracles
- **Liquidation Protection**: Automatic liquidation mechanism when collateral ratios fall below 120%
- **SIP-010 Compliance**: Full compatibility with Stacks fungible token standard
- **Pause/Unpause Functionality**: Emergency controls for contract administration
- **Transparent Position Tracking**: View collateral ratios and positions in real-time

## 🔧 Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Token Standard**: SIP-010 (Fungible Token)
- **Token Symbol**: sGOLD
- **Decimals**: 6
- **Minimum Collateral Ratio**: 150%
- **Liquidation Threshold**: 120%
- **Clarity Version**: 2
- **Epoch**: 2.5

## 📋 Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) for smart contract development
- [Node.js](https://nodejs.org/) (v16 or later)
- [Stacks Wallet](https://wallet.hiro.so/) for blockchain interaction

## 🚀 Installation

1. **Clone the repository**:
   ```bash
   git clone https://github.com/your-username/onchain-gold.git
   cd onchain-gold
   ```

2. **Navigate to contract directory**:
   ```bash
   cd onchain-gold_contract
   ```

3. **Install dependencies**:
   ```bash
   npm install
   ```

4. **Check contract syntax**:
   ```bash
   clarinet check
   ```

## 📖 Usage Examples

### Minting sGOLD Tokens

To mint sGOLD tokens, you need to deposit STX as collateral:

```clarity
;; Mint sGOLD by depositing 1000 microSTX as collateral
(contract-call? .onchain-gold mint-sgold u1000000)
```

### Burning sGOLD Tokens

Burn sGOLD tokens to reduce debt and potentially retrieve excess collateral:

```clarity
;; Burn 500 micro-sGOLD tokens
(contract-call? .onchain-gold burn-sgold u500000)
```

### Checking User Position

View your current collateral and debt position:

```clarity
;; Get user position details
(contract-call? .onchain-gold get-user-position 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Checking Collateral Ratio

Monitor your collateral ratio to avoid liquidation:

```clarity
;; Get collateral ratio for a user
(contract-call? .onchain-gold get-collateral-ratio 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## 🔍 Contract Functions Documentation

### Core Functions

#### `mint-sgold (stx-amount uint)`
Mints sGOLD tokens by depositing STX collateral.
- **Parameters**: `stx-amount` - Amount of STX to deposit (in microSTX)
- **Returns**: Amount of sGOLD minted
- **Requirements**: Contract must not be paused, amount > 0

#### `burn-sgold (sgold-amount uint)`
Burns sGOLD tokens and returns excess collateral if available.
- **Parameters**: `sgold-amount` - Amount of sGOLD to burn (in micro-sGOLD)
- **Returns**: Amount of excess collateral returned
- **Requirements**: Must own sufficient sGOLD tokens

#### `liquidate-position (user principal)`
Liquidates an undercollateralized position.
- **Parameters**: `user` - Principal of the user to liquidate
- **Requirements**: User's collateral ratio must be below 120%

### Oracle Functions

#### `set-oracle (new-oracle principal)`
Sets the authorized oracle address (owner only).
- **Parameters**: `new-oracle` - Principal of the oracle

#### `update-gold-price (new-price uint)`
Updates the gold price in USD cents (oracle only).
- **Parameters**: `new-price` - New gold price in cents

#### `update-stx-price (new-price uint)`
Updates the STX price in USD cents (oracle only).
- **Parameters**: `new-price` - New STX price in cents

### Admin Functions

#### `pause-contract()` / `unpause-contract()`
Emergency pause/unpause functionality (owner only).

### Read-Only Functions

#### `get-user-position (user principal)`
Returns user's collateral, debt, and collateral ratio.

#### `get-collateral-ratio (user principal)`
Calculates and returns the collateral ratio for a user.

#### `get-max-mintable (stx-amount uint)`
Calculates maximum sGOLD mintable for given STX amount.

#### `get-gold-price()` / `get-stx-price()`
Returns current oracle prices.

## 🚀 Deployment Guide

### Local Development

1. **Start Clarinet console**:
   ```bash
   clarinet console
   ```

2. **Deploy contract**:
   ```clarity
   ::deploy_contracts
   ```

### Testnet Deployment

1. **Configure testnet settings** in `settings/Testnet.toml`

2. **Deploy to testnet**:
   ```bash
   clarinet deployments generate --testnet
   clarinet deployments apply --testnet
   ```

### Mainnet Deployment

1. **Configure mainnet settings** in `settings/Mainnet.toml`

2. **Deploy to mainnet**:
   ```bash
   clarinet deployments generate --mainnet
   clarinet deployments apply --mainnet
   ```

## 🧪 Testing

Run the test suite:

```bash
npm test
```

Or with Clarinet:

```bash
clarinet test
```

## 🛡️ Security Notes

### Important Risks and Considerations

1. **Oracle Dependency**: The system relies on trusted oracles for price feeds. Oracle failures or manipulation could affect the system.

2. **Liquidation Risk**: Positions with collateral ratios below 120% are subject to liquidation. Monitor your positions carefully.

3. **Smart Contract Risk**: As with all DeFi protocols, smart contract bugs could result in loss of funds.

4. **Price Volatility**: Extreme price movements in STX or gold could lead to rapid liquidations.

### Best Practices

- **Maintain High Collateral Ratios**: Keep well above the 150% minimum to avoid liquidation
- **Monitor Positions**: Regularly check your collateral ratio
- **Start Small**: Begin with small amounts to understand the system
- **Understand Liquidation**: Know the liquidation threshold (120%) and process

### Security Audits

This contract has not been formally audited. Use at your own risk and consider getting a professional security audit before mainnet deployment.

## 📊 System Parameters

| Parameter | Value | Description |
|-----------|--------|-------------|
| Minimum Collateral Ratio | 150% | Required ratio to mint sGOLD |
| Liquidation Threshold | 120% | Ratio below which liquidation occurs |
| Token Decimals | 6 | sGOLD token precision |
| Initial Gold Price | $2,000.00 | Default gold price (updatable) |
| Initial STX Price | $1.00 | Default STX price (updatable) |

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/new-feature`
3. Commit your changes: `git commit -am 'Add new feature'`
4. Push to the branch: `git push origin feature/new-feature`
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 📞 Support

For questions, issues, or contributions:

- Open an issue on GitHub
- Join our community discussions
- Review the [Stacks documentation](https://docs.stacks.co/)
- Check [Clarity language reference](https://docs.stacks.co/clarity/)

## ⚠️ Disclaimer

This software is experimental and provided "as is" without warranties. Users interact with this protocol at their own risk. The synthetic nature of sGOLD means it tracks gold prices but is not backed by physical gold. Always do your own research and consider the risks before using any DeFi protocol.