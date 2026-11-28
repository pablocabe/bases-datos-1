DELIMITER //

CREATE TRIGGER actualizar_stock
AFTER INSERT ON DEVOLUCION
FOR EACH ROW
BEGIN
    DECLARE cantidad int;
    DECLARE capacidad int;
    
    SELECT unidades_por_caja
    INTO capacidad
    FROM producto
    WHERE producto.id_producto = NEW.id_producto;

    SET cantidad = capacidad * NEW.cantidad_cajas;

    UPDATE INVENTARIO
    SET stock_unidades = stock_unidades + cantidad
    WHERE id_bodega = NEW.id_bodega AND id_producto = NEW.id_producto;
    
END //

DELIMITER ;