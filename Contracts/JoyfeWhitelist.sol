// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title JoyfeWhitelist
/// @notice Registro de direcciones permitidas y baneadas de JoyfeGame.
/// @dev Pueden modificarlo el owner y el contrato JoyfeGame (`game`).
contract JoyfeWhitelist is Ownable {
    // ---------------------------------------------------------------
    // Tipos
    // ---------------------------------------------------------------

    /// @notice Estados posibles de una dirección.
    enum Estado {
        SinRegistrar,
        Permitida,
        Baneada
    }

    // ---------------------------------------------------------------
    // Variables de estado
    // ---------------------------------------------------------------

    /// @notice Contrato JoyfeGame, autorizado a permitir y banear.
    address public game;

    /// @dev Estado de cada dirección. Por defecto todas están en SinRegistrar.
    mapping(address => Estado) private estados;

    // ---------------------------------------------------------------
    // Eventos
    // ---------------------------------------------------------------

    /// @notice Se emite al permitir una dirección.
    event DireccionPermitida(address indexed cuenta);

    /// @notice Se emite al banear una dirección.
    event DireccionBaneada(address indexed cuenta);

    /// @notice Se emite cuando el owner desbanea una dirección.
    event DireccionDesbaneada(address indexed cuenta);

    /// @notice Se emite cuando el owner cambia el contrato del juego.
    event GameActualizado(address indexed anterior, address indexed nuevo);

    // ---------------------------------------------------------------
    // Errores
    // ---------------------------------------------------------------

    /// @notice Quien llama no es ni el owner ni JoyfeGame.
    error NoAutorizado(address cuenta);

    /// @notice La dirección está baneada y no se puede permitir sin desbanear antes.
    error JugadorBaneado(address jugador);

    /// @notice Se intenta desbanear una dirección que no está baneada.
    error NoEstaBaneada(address cuenta);

    /// @notice Se ha pasado la dirección cero.
    error DireccionCero();

    // ---------------------------------------------------------------
    // Modificadores
    // ---------------------------------------------------------------

    /// @dev Deja pasar solo al owner o al contrato JoyfeGame.
    modifier onlyOwnerOrGame() {
        if (msg.sender != owner() && msg.sender != game) {
            revert NoAutorizado(msg.sender);
        }
        _;
    }

    // ---------------------------------------------------------------
    // Constructor
    // ---------------------------------------------------------------

    /// @notice Quien despliega queda como owner.
    constructor() Ownable(msg.sender) {}

    // ---------------------------------------------------------------
    // Funciones external
    // ---------------------------------------------------------------

    /// @notice Define qué contrato JoyfeGame puede gestionar la whitelist.
    /// @param nuevoGame Dirección de JoyfeGame.
    function setGame(address nuevoGame) external onlyOwner {
        if (nuevoGame == address(0)) revert DireccionCero();
        emit GameActualizado(game, nuevoGame);
        game = nuevoGame;
    }

    /// @notice Permite una dirección. Falla si está baneada.
    /// @param cuenta Dirección a permitir.
    function allow(address cuenta) external onlyOwnerOrGame {
        if (cuenta == address(0)) revert DireccionCero();
        if (estados[cuenta] == Estado.Baneada) revert JugadorBaneado(cuenta);
        estados[cuenta] = Estado.Permitida;
        emit DireccionPermitida(cuenta);
    }

    /// @notice Banea una dirección (esté permitida o sin registrar).
    /// @param cuenta Dirección a banear.
    function ban(address cuenta) external onlyOwnerOrGame {
        if (cuenta == address(0)) revert DireccionCero();
        estados[cuenta] = Estado.Baneada;
        emit DireccionBaneada(cuenta);
    }

    /// @notice Quita el baneo. La dirección vuelve a SinRegistrar y hay que permitirla de nuevo.
    /// @dev Solo el owner, de forma explícita, como pide el enunciado.
    /// @param cuenta Dirección a desbanear.
    function unban(address cuenta) external onlyOwner {
        if (estados[cuenta] != Estado.Baneada) revert NoEstaBaneada(cuenta);
        estados[cuenta] = Estado.SinRegistrar;
        emit DireccionDesbaneada(cuenta);
    }

    /// @notice Indica si una dirección está permitida.
    function isAllowed(address cuenta) external view returns (bool) {
        return estados[cuenta] == Estado.Permitida;
    }

    /// @notice Indica si una dirección está baneada.
    function isBanned(address cuenta) external view returns (bool) {
        return estados[cuenta] == Estado.Baneada;
    }

    /// @notice Devuelve el estado de una dirección (0 SinRegistrar, 1 Permitida, 2 Baneada).
    function getEstado(address cuenta) external view returns (Estado) {
        return estados[cuenta];
    }
}
