// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {JoyfeToken} from "./JoyfeToken.sol";
import {JoyfeWhitelist} from "./JoyfeWhitelist.sol";

/// @title JoyfeGame
/// @notice Punto de entrada del juego: alta de jugadores, swap ETH->JOY,
///         catálogo de ítems, compras y regalos de ítems.
/// @dev Llama a JoyfeWhitelist (permisos) y a JoyfeToken (mint y transferFrom).
///      Cuando el saldo de ETH llega al umbral, lo envía solo al owner.
contract JoyfeGame is Ownable, ReentrancyGuard {
    // ---------------------------------------------------------------
    // Tipos
    // ---------------------------------------------------------------

    /// @notice Perfil de un jugador. Solo datos de juego, nada personal.
    struct Jugador {
        string nick;
        uint256 fechaAlta;
        uint256 itemsComprados;
        bool registrado;
    }

    /// @notice Ítem del catálogo.
    struct Item {
        string nombre;
        uint256 precio; // en unidades mínimas de JOY (18 decimales)
        uint256 stock;
        bool activo;
    }

    // ---------------------------------------------------------------
    // Variables de estado
    // ---------------------------------------------------------------

    /// @notice JOY que se reciben por cada 1 ETH.
    uint256 public constant TASA_CAMBIO = 1000;

    /// @notice Longitud máxima del nick en bytes.
    uint256 public constant MAX_NICK = 32;

    /// @notice Contrato del token JOY.
    JoyfeToken public immutable token;

    /// @notice Contrato de la whitelist.
    JoyfeWhitelist public immutable whitelist;

    /// @notice Saldo de ETH a partir del cual se envía todo al owner.
    uint256 public immutable umbralRetirada;

    /// @notice Número de ítems creados. Los ids van de 0 a totalItems - 1.
    uint256 public totalItems;

    mapping(address => Jugador) private jugadores;
    mapping(uint256 => Item) private items;
    /// @dev jugador => idItem => unidades que tiene.
    mapping(address => mapping(uint256 => uint256)) private inventario;

    // ---------------------------------------------------------------
    // Eventos
    // ---------------------------------------------------------------

    event JugadorRegistrado(address indexed jugador, string nick);
    event TokensComprados(address indexed jugador, uint256 ethPagado, uint256 joyRecibidos);
    event ItemCreado(uint256 indexed idItem, string nombre, uint256 precio, uint256 stock);
    event ItemEstadoCambiado(uint256 indexed idItem, bool activo);
    event ItemComprado(address indexed jugador, uint256 indexed idItem, uint256 precio);
    event ItemRegalado(address indexed de, address indexed para, uint256 indexed idItem);
    event FondosRetirados(address indexed owner, uint256 cantidad);

    // ---------------------------------------------------------------
    // Errores
    // ---------------------------------------------------------------

    error JugadorBaneado(address jugador);
    error JugadorNoPermitido(address jugador);
    error JugadorNoRegistrado(address jugador);
    error JugadorYaRegistrado(address jugador);
    error NickInvalido();
    error CantidadInvalida();
    error ItemNoExiste(uint256 idItem);
    error ItemInactivo(uint256 idItem);
    error SinStock(uint256 idItem);
    error ItemNoEnInventario(uint256 idItem);
    error PagoFallido();
    error RetiradaFallida();
    error DireccionCero();

    // ---------------------------------------------------------------
    // Modificadores
    // ---------------------------------------------------------------

    /// @dev El que llama debe estar registrado, permitido y no baneado.
    modifier onlyRegisteredPlayer() {
        _comprobarJugadorActivo(msg.sender);
        _;
    }

    /// @dev El ítem debe existir.
    modifier itemExiste(uint256 idItem) {
        if (idItem >= totalItems) revert ItemNoExiste(idItem);
        _;
    }

    // ---------------------------------------------------------------
    // Constructor
    // ---------------------------------------------------------------

    /// @param tokenAddr Dirección de JoyfeToken ya desplegado.
    /// @param whitelistAddr Dirección de JoyfeWhitelist ya desplegada.
    /// @param umbral Umbral de retirada en wei (pruebas: 0.01 ETH; producción: 10 ETH).
    constructor(address tokenAddr, address whitelistAddr, uint256 umbral) Ownable(msg.sender) {
        if (tokenAddr == address(0) || whitelistAddr == address(0)) revert DireccionCero();
        if (umbral == 0) revert CantidadInvalida();
        token = JoyfeToken(tokenAddr);
        whitelist = JoyfeWhitelist(whitelistAddr);
        umbralRetirada = umbral;
    }

    // ---------------------------------------------------------------
    // receive
    // ---------------------------------------------------------------

    /// @notice Acepta ETH enviado directamente y también comprueba el umbral.
    receive() external payable {
        _retirarSiSuperaUmbral();
    }

    // ---------------------------------------------------------------
    // Funciones external: administración (owner)
    // ---------------------------------------------------------------

    /// @notice Da de alta a una dirección en la whitelist (F-3).
    function permitirJugador(address cuenta) external onlyOwner {
        whitelist.allow(cuenta);
    }

    /// @notice Banea una dirección en la whitelist (F-3).
    function banearJugador(address cuenta) external onlyOwner {
        whitelist.ban(cuenta);
    }

    /// @notice Crea un ítem en el catálogo, activo desde el inicio (F-6).
    /// @param nombre Nombre del ítem.
    /// @param precio Precio en unidades mínimas de JOY (1 JOY = 1e18).
    /// @param stock Unidades disponibles.
    /// @return idItem Id asignado al ítem.
    function crearItem(string calldata nombre, uint256 precio, uint256 stock)
        external
        onlyOwner
        returns (uint256 idItem)
    {
        if (bytes(nombre).length == 0 || precio == 0) revert CantidadInvalida();
        idItem = totalItems;
        items[idItem] = Item({nombre: nombre, precio: precio, stock: stock, activo: true});
        totalItems++;
        emit ItemCreado(idItem, nombre, precio, stock);
    }

    /// @notice Activa o desactiva un ítem (F-6).
    function setItemActivo(uint256 idItem, bool activo) external onlyOwner itemExiste(idItem) {
        items[idItem].activo = activo;
        emit ItemEstadoCambiado(idItem, activo);
    }

    // ---------------------------------------------------------------
    // Funciones external: jugadores
    // ---------------------------------------------------------------

    /// @notice Una dirección permitida se registra con un nick (F-4).
    /// @param nick_ Nick del jugador (1 a 32 bytes). No poner datos personales.
    function registrarse(string calldata nick_) external {
        if (whitelist.isBanned(msg.sender)) revert JugadorBaneado(msg.sender);
        if (!whitelist.isAllowed(msg.sender)) revert JugadorNoPermitido(msg.sender);
        if (jugadores[msg.sender].registrado) revert JugadorYaRegistrado(msg.sender);
        uint256 len = bytes(nick_).length;
        if (len == 0 || len > MAX_NICK) revert NickInvalido();

        jugadores[msg.sender] = Jugador({
            nick: nick_,
            fechaAlta: block.timestamp,
            itemsComprados: 0,
            registrado: true
        });
        emit JugadorRegistrado(msg.sender, nick_);
    }

    /// @notice Envía ETH y recibe JOY al tipo fijo TASA_CAMBIO (F-5).
    ///         Si el saldo llega al umbral, se envía al owner en la misma TX (F-9).
    function comprarTokens() external payable onlyRegisteredPlayer nonReentrant {
        if (msg.value == 0) revert CantidadInvalida();
        // ETH y JOY tienen 18 decimales, así que basta con multiplicar.
        uint256 cantidadJoy = msg.value * TASA_CAMBIO;
        token.mint(msg.sender, cantidadJoy);
        emit TokensComprados(msg.sender, msg.value, cantidadJoy);

        _retirarSiSuperaUmbral();
    }

    /// @notice Compra un ítem pagando en JOY (F-7). Antes hay que hacer
    ///         approve(JoyfeGame, precio) en JoyfeToken.
    function comprarItem(uint256 idItem) external onlyRegisteredPlayer itemExiste(idItem) nonReentrant {
        Item storage item = items[idItem];
        if (!item.activo) revert ItemInactivo(idItem);
        if (item.stock == 0) revert SinStock(idItem);

        // Efectos primero (checks-effects-interactions)
        item.stock--;
        inventario[msg.sender][idItem]++;
        jugadores[msg.sender].itemsComprados++;

        // Interacción: los JOY pasan del jugador al contrato del juego
        bool ok = token.transferFrom(msg.sender, address(this), item.precio);
        if (!ok) revert PagoFallido();

        emit ItemComprado(msg.sender, idItem, item.precio);
    }

    /// @notice Funcionalidad libre (F-10): regala una unidad de un ítem a otro jugador.
    /// @param para Jugador que recibe el ítem (registrado y no baneado).
    /// @param idItem Ítem que se regala.
    function regalarItem(address para, uint256 idItem) external onlyRegisteredPlayer itemExiste(idItem) {
        _comprobarJugadorActivo(para);
        if (inventario[msg.sender][idItem] == 0) revert ItemNoEnInventario(idItem);

        inventario[msg.sender][idItem]--;
        inventario[para][idItem]++;
        emit ItemRegalado(msg.sender, para, idItem);
    }

    // ---------------------------------------------------------------
    // Funciones external view (F-8)
    // ---------------------------------------------------------------

    /// @notice Devuelve el perfil de un jugador.
    function getPerfil(address jugador) external view returns (Jugador memory) {
        if (!jugadores[jugador].registrado) revert JugadorNoRegistrado(jugador);
        return jugadores[jugador];
    }

    /// @notice Devuelve los ítems que tiene un jugador y cuántas unidades de cada uno.
    /// @return ids Ids de los ítems que posee.
    /// @return cantidades Unidades de cada ítem (misma posición que en `ids`).
    function getInventario(address jugador)
        external
        view
        returns (uint256[] memory ids, uint256[] memory cantidades)
    {
        uint256 n;
        for (uint256 i = 0; i < totalItems; i++) {
            if (inventario[jugador][i] > 0) n++;
        }
        ids = new uint256[](n);
        cantidades = new uint256[](n);
        uint256 j;
        for (uint256 i = 0; i < totalItems; i++) {
            uint256 c = inventario[jugador][i];
            if (c > 0) {
                ids[j] = i;
                cantidades[j] = c;
                j++;
            }
        }
    }

    /// @notice Devuelve los datos de un ítem del catálogo.
    function getItem(uint256 idItem) external view itemExiste(idItem) returns (Item memory) {
        return items[idItem];
    }

    // ---------------------------------------------------------------
    // Funciones private
    // ---------------------------------------------------------------

    /// @dev Si el saldo del contrato alcanza el umbral, envía todo al owner (F-9).
    ///      Se llama cada vez que el contrato recibe ETH, que es el único momento
    ///      en que el saldo puede subir.
    function _retirarSiSuperaUmbral() private {
        uint256 saldo = address(this).balance;
        if (saldo >= umbralRetirada) {
            address destino = owner();
            (bool ok, ) = payable(destino).call{value: saldo}("");
            if (!ok) revert RetiradaFallida();
            emit FondosRetirados(destino, saldo);
        }
    }

    /// @dev Revierte si la cuenta está baneada, no permitida o no registrada.
    function _comprobarJugadorActivo(address cuenta) private view {
        if (whitelist.isBanned(cuenta)) revert JugadorBaneado(cuenta);
        if (!whitelist.isAllowed(cuenta)) revert JugadorNoPermitido(cuenta);
        if (!jugadores[cuenta].registrado) revert JugadorNoRegistrado(cuenta);
    }
}
