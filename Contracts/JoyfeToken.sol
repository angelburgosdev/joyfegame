// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title JoyfeToken
/// @notice Moneda del juego JoyfeGame (símbolo JOY, 18 decimales).
/// @dev Solo la dirección guardada en `minter` (el contrato JoyfeGame) puede emitir tokens.
contract JoyfeToken is ERC20, Ownable {
    // ---------------------------------------------------------------
    // Variables de estado
    // ---------------------------------------------------------------

    /// @notice Dirección autorizada para mintear (será JoyfeGame).
    address public minter;

    // ---------------------------------------------------------------
    // Eventos
    // ---------------------------------------------------------------

    /// @notice Se emite cuando el owner cambia la dirección autorizada para mintear.
    /// @param anterior Minter anterior.
    /// @param nuevo Minter nuevo.
    event MinterActualizado(address indexed anterior, address indexed nuevo);

    // ---------------------------------------------------------------
    // Errores
    // ---------------------------------------------------------------

    /// @notice La cuenta que llama no tiene permiso para mintear.
    /// @param cuenta Dirección que intentó mintear.
    error MinterNoAutorizado(address cuenta);

    /// @notice Se ha pasado la dirección cero donde no se permite.
    error DireccionCero();

    // ---------------------------------------------------------------
    // Modificadores
    // ---------------------------------------------------------------

    /// @dev Solo deja pasar a la dirección guardada en `minter`.
    modifier onlyMinter() {
        if (msg.sender != minter) revert MinterNoAutorizado(msg.sender);
        _;
    }

    // ---------------------------------------------------------------
    // Constructor
    // ---------------------------------------------------------------

    /// @notice Crea el token. Quien despliega queda como owner.
    constructor() ERC20("Joyfe Token", "JOY") Ownable(msg.sender) {}

    // ---------------------------------------------------------------
    // Funciones external
    // ---------------------------------------------------------------

    /// @notice Cambia la dirección autorizada para mintear.
    /// @param nuevoMinter Dirección de JoyfeGame (o la que corresponda).
    function setMinter(address nuevoMinter) external onlyOwner {
        if (nuevoMinter == address(0)) revert DireccionCero();
        emit MinterActualizado(minter, nuevoMinter);
        minter = nuevoMinter;
    }

    /// @notice Emite tokens nuevos. Solo puede llamarla el minter.
    /// @param to Cuenta que recibe los tokens.
    /// @param amount Cantidad en unidades mínimas (18 decimales).
    function mint(address to, uint256 amount) external onlyMinter {
        _mint(to, amount);
    }
}
