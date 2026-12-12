# Datos del despliegue

Red testnet: Sepolia
EOA del despliegue (owner): 0x770Cf775291b1f63ec7951Fccf1dfc8938813c9d

| Contrato        | Address                                    | Verificado (enlace) |
|-----------------|--------------------------------------------|---------------------|
| JoyfeToken      | 0x4f57709d571eEbe7c6A9d9F55a2ec805f9756202 | https://sepolia.etherscan.io/address/0x4f57709d571eEbe7c6A9d9F55a2ec805f9756202#code |
| JoyfeWhitelist  | 0xBD54AA6AA1fDed34d9c4043f8c45df4489bd2d07 | https://sepolia.etherscan.io/address/0xBD54AA6AA1fDed34d9c4043f8c45df4489bd2d07#code |
| JoyfeGame       | 0xbe89B18A5F2549Db24aC8157dDc8251a1FDF4777 | https://sepolia.etherscan.io/address/0xbe89B18A5F2549Db24aC8157dDc8251a1FDF4777#code |

Cuentas usadas en las pruebas:
- Owner: 0x770Cf775291b1f63ec7951Fccf1dfc8938813c9d
- Jugador "neo": 0x7614E58A36ED26e65375e6654230c109E670908C
- Cuenta no permitida / baneada ("Instruso"): 0x318efc5b30638da518f53a521e98a1c737a3c69d

| Requisito | Prueba realizada                                                         | TX hash |
|-----------|--------------------------------------------------------------------------|---------|
| F-1       | Mint desde cuenta no autorizada (revierte con MinterNoAutorizado)       | 0x1afde81cb1d9bad668091fc9f5e01313349d32da3ab0dfcb2b30cf2b2f179d65 |
| F-2       | ban() de una dirección en JoyfeWhitelist (antes allow; allow posterior revierte) | 0x08e05aada49d0310cef9d6519dd000664c5975173a3f23087116f9c3e9cab1bf |
| F-3       | permitirJugador() y banearJugador() desde JoyfeGame                      | 0xd6224aa1fc3abef5bdf6fbc1f8c785c37d4be67f6defae02e05b2e6a883efdf3 |
| F-4       | Registro del jugador "neo" (y rechazo de una dirección no permitida)    | 0x6802c8c26290cbe45c37a04aad4d79092330ffa9b14a536a0414e0b0d9dc01f0 |
| F-5       | Swap 0,004 ETH → 4 JOY                                                   | 0x4ad7508e232bb47f3784852f649bff4c40ea8ca9dd16cce68259057e98f36f56 |
| F-6       | crearItem("Espada", 2 JOY, 5) + setItemActivo                            | 0x10479390a7d1aa14c9d5074b4ea8f5b27ff2df45cb2eb0cd878d39b46c6b1b3c |
| F-7       | approve + comprarItem(0), stock 5 → 4                                    | 0x9e9b4ab01a957ac24647f41316e45b3e9d8c7927829ecc91cf05019b04305e17 |
| F-8       | getPerfil / getInventario del jugador "neo"                              | Consulta (view), sin transacción |
| F-9       | Swap de 0,006 ETH que alcanza el umbral (0,01 ETH) y envía el saldo al owner | 0x4bf8cb2743dea392756877b66c69486d7201335c00a64d7363ba9aa6d703e1c4 |
| F-10      | regalarItem: "neo" regala la Espada al jugador "morfeo"                  | 0x69cd0af7caf4e9bae2173ea02a4c29627e34a652fa3b71a54e416ac69ad616ac |
