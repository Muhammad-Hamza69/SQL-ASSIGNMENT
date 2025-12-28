--Q1. List top 5 customers by total order amount.
--Retrieve the top 5 customers who have spent the most across all sales orders. Show CustomerID, CustomerName, and TotalSpent.

SELECT 
	 TOP(5)
	 C.CustomerID,
	 C.Name,
	 SUM(TotalAmount) AS TOTAL_ORDER_AMOUNT
FROM [dbo].[Customer] AS C
INNER JOIN [dbo].[SalesOrder] AS O
ON C.CustomerID = O.CustomerID
GROUP BY C.CustomerID,C.Name
ORDER BY TOTAL_ORDER_AMOUNT DESC

--Q2. Find the number of products supplied by each supplier.
--Display SupplierID, SupplierName, and ProductCount. Only include suppliers that have more than 10 products.

SELECT 
	S.SupplierID,
	S.Name AS SUPLIER_NAME,
	COUNT(DISTINCT P.Name) AS PRODUCT_COUNT
FROM [dbo].[Supplier] AS S
INNER JOIN [dbo].[PurchaseOrder] AS PO
ON S.SupplierID = PO.SupplierID
INNER JOIN [dbo].[PurchaseOrderDetail] AS POD
ON PO.OrderID = POD.OrderID
INNER JOIN [dbo].[Product] AS P
ON P.ProductID = POD.ProductID
GROUP BY S.SupplierID, S.Name
HAVING COUNT(DISTINCT P.Name) > 10


--Q3. Identify products that have been ordered but never returned.
--Show ProductID, ProductName, and total order quantity.

--SELECT *
--FROM [dbo].[Product] AS P
--INNER JOIN	[dbo].[SalesOrderDetail] AS SOD
--ON P.ProductID = SOD.ProductID
--WHERE SOD.ProductID NOT IN (
--SELECT 
--	ProductID
--FROM [dbo].[ReturnDetail]
--)

SELECT 
     P.ProductID, 
     P.Name AS ProductName, 
     SUM(SOD.Quantity) AS TotalOrderQuantity
FROM [dbo].[product] AS P
INNER JOIN [dbo].[salesorderdetail] AS SOD 
    ON P.ProductID = SOD.ProductID
WHERE P.ProductID NOT IN (
    SELECT ProductID 
    FROM [dbo].[returndetail]
)
GROUP BY P.ProductID, P.Name;

--Q4. For each category, find the most expensive product.
--Display CategoryID, CategoryName, ProductName, and Price. Use a subquery to get the max price per category.

SELECT 
    c.CategoryID, 
    c.Name AS CategoryName, 
    p.Name AS ProductName, 
    p.Price
FROM category c
JOIN product p ON c.CategoryID = p.CategoryID
WHERE p.Price = (
    SELECT MAX(p2.Price)
    FROM product p2
    WHERE p2.CategoryID = p.CategoryID
);





--Q5. List all sales orders with customer name, product name, category, and supplier.
--For each sales order, display:
--OrderID, CustomerName, ProductName, CategoryName, SupplierName, and Quantity.

SELECT 
    so.OrderID, 
    c.Name AS CustomerName, 
    p.Name AS ProductName, 
    cat.Name AS CategoryName, 
    m.Name AS SupplierName, 
    sod.Quantity
FROM salesorder so
JOIN customer c ON so.CustomerID = c.CustomerID
JOIN salesorderdetail sod ON so.OrderID = sod.OrderID
JOIN product p ON sod.ProductID = p.ProductID
JOIN category cat ON p.CategoryID = cat.CategoryID
JOIN manufacturer m ON p.ManufacturerID = m.ManufacturerID;



--Q6. Find all shipments with details of warehouse, manager, and products shipped.
--Display:
--ShipmentID, WarehouseName, ManagerName, ProductName, QuantityShipped, and TrackingNumber.


SELECT 
    s.ShipmentID, 
    w.Name AS WarehouseName, 
    e.Name AS ManagerName, 
    p.Name AS ProductName, 
    sd.Quantity AS QuantityShipped, 
    s.TrackingNumber
FROM shipment s
JOIN warehouse w ON s.WarehouseID = w.WarehouseID
JOIN employee e ON w.ManagerID = e.EmployeeID
JOIN shipmentdetail sd ON s.ShipmentID = sd.ShipmentID
JOIN product p ON sd.ProductID = p.ProductID;


--Q7. Find the top 3 highest-value orders per customer using RANK(). Display CustomerID, CustomerName, OrderID, and TotalAmount.

WITH RankedSales AS (
    SELECT 
        c.CustomerID, 
        c.Name AS CustomerName, 
        so.OrderID, 
        so.TotalAmount,
        RANK() OVER (PARTITION BY c.CustomerID ORDER BY so.TotalAmount DESC) as OrderRank
    FROM customer c
    JOIN salesorder so ON c.CustomerID = so.CustomerID
)
SELECT 
    CustomerID, 
    CustomerName, 
    OrderID, 
    TotalAmount
FROM RankedSales
WHERE OrderRank <= 3;

--Q8. For each product, show its sales history with the previous and next sales quantities (based on order date). Display ProductID, ProductName, OrderID, OrderDate, Quantity, PrevQuantity, and NextQuantity.

SELECT 
    p.ProductID, 
    p.Name AS ProductName, 
    so.OrderID, 
    so.OrderDate, 
    sod.Quantity,
    LAG(sod.Quantity) OVER (PARTITION BY p.ProductID ORDER BY so.OrderDate) AS PrevQuantity,
    LEAD(sod.Quantity) OVER (PARTITION BY p.ProductID ORDER BY so.OrderDate) AS NextQuantity
FROM product p
JOIN salesorderdetail sod ON p.ProductID = sod.ProductID
JOIN salesorder so ON sod.OrderID = so.OrderID
ORDER BY p.ProductID, so.OrderDate;


--Q9. Create a view named vw_CustomerOrderSummary that shows for each customer:
--CustomerID, CustomerName, TotalOrders, TotalAmountSpent, and LastOrderDate.

CREATE VIEW vw_CustomerOrderSummary AS
SELECT 
    c.CustomerID, 
    c.Name AS CustomerName, 
    COUNT(so.OrderID) AS TotalOrders, 
    SUM(so.TotalAmount) AS TotalAmountSpent, 
    MAX(so.OrderDate) AS LastOrderDate
FROM customer c
LEFT JOIN salesorder so ON c.CustomerID = so.CustomerID
GROUP BY c.CustomerID, c.Name;


--Q10. Write a stored procedure sp_GetSupplierSales that takes a SupplierID as input and returns the total sales amount for all products supplied by that supplier.
CREATE PROCEDURE sp_GetSupplierSales
    @SupplierID INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        s.SupplierID,
        s.Name AS SupplierName,
        SUM(sod.TotalAmount) AS TotalSalesAmount
    FROM supplier s
    INNER JOIN purchaseorder po
        ON s.SupplierID = po.SupplierID
    INNER JOIN purchasedetail pd
        ON po.OrderID = pd.OrderID
    INNER JOIN product p
        ON pd.ProductID = p.ProductID
    INNER JOIN salesorderdetail sod
        ON p.ProductID = sod.ProductID
    WHERE s.SupplierID = @SupplierID
    GROUP BY s.SupplierID, s.Name;
END;

