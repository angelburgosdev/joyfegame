# JoyfeGame

Es un juego en el que podemos usar su propia moneda ficticia, llamada JOY, que va vinculada a la red de pruebas Sepolia.

Una vez en el juego, como usuario te puedes registrar con un nick, comprar JOY, comprar ítems y regalarlos a otros usuarios. Crear ítems y activarlos o desactivarlos solo lo puede hacer el owner.

## Contratos

### JoyfeToken

JoyfeToken es la moneda del juego, con la que se pueden comprar ítems y realizar transacciones entre usuarios.

[ESCRIBE AQUÍ, CON TUS PALABRAS, QUIÉN ES EL ÚNICO QUE PUEDE CREAR JOY Y POR QUÉ EL OWNER NO PUEDE]

### JoyfeWhitelist

JoyfeWhitelist básicamente admite jugadores o banea del juego a determinados usuarios. Cada dirección tiene tres estados (un enum): SinRegistrar, cuando no tiene nada asignado; Permitida; o Baneada.

### JoyfeGame

Para que los contratos funcionen juntos, al desplegar JoyfeGame le pasé las direcciones de los otros dos contratos (JoyfeToken y JoyfeWhitelist) para integrarlos. Después hice setMinter en JoyfeToken, que le da permiso a JoyfeGame para mintear los JOY, y setGame en JoyfeWhitelist, para que pueda permitir y banear jugadores.

Hay que hacer approve antes de comprar un ítem para dar permiso a JoyfeGame a coger de la cuenta del jugador los JOY correspondientes al precio del ítem.

## Retirada automática del ETH

El owner establece un límite de ETH al desplegar el contrato. JoyfeGame va recopilando el ETH que pagan los jugadores y, cuando llega a ese límite, se lo envía automáticamente al owner.

No hace falta ningún programa externo porque la comprobación está dentro de la función comprarTokens, y se hace justo cuando el jugador envía ETH, que es el único momento en el que el saldo puede subir.

En las pruebas he usado un umbral de 0,01 ETH porque en Sepolia el faucet da muy poco ETH al día, así era más sencillo probarlo. En producción sería 10 ETH.

## Funcionalidad libre: regalar ítems

Además cuenta con la función regalarItem, en la que introduces la dirección del otro usuario, seleccionas el id del ítem que quieres regalar y listo.
