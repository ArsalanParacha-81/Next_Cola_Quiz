-- Q1. List top 5 customers by total order amount.
-- Retrieve the top 5 customers who have spent the most across all sales orders. Show CustomerID, CustomerName, and TotalSpent.

select * from SalesOrder as s
inner join Customer as c
on s.CustomerID = c.CustomerID;

select * from Customer as c
inner join SalesOrder as s
on c.CustomerID = s.CustomerID;

select 
	CustomerID, Name from Customer;

select
	CustomerID, TotalAmount from SalesOrder;

select Top 5
	c.CustomerID,
	c.Name,
	sum (s.TotalAmount) as TotalSpent
from Customer c
	join SalesOrder s
	on c.CustomerID = s.CustomerID
Group by
	c.CustomerID,
	c.Name
Order by
	TotalSpent DESC;

--Q2. Find the number of products supplied by each supplier.
--Display SupplierID, SupplierName, and ProductCount. Only include suppliers that have more than 10 products.

select * from supplier;
select * from purchaseorder;
select SupplierID, Name from Supplier;
select * from Product;

SELECT 
    s.SupplierID, 
    s.Name AS SupplierName, 
    COUNT(DISTINCT pod.ProductID) AS ProductCount
FROM dbo.Supplier s
JOIN dbo.PurchaseOrder po ON s.SupplierID = po.SupplierID
JOIN dbo.PurchaseOrderDetail pod ON po.OrderID = pod.OrderID -- Fixed column name here
GROUP BY s.SupplierID, s.Name
ORDER BY ProductCount DESC;

--Q3. Identify products that have been ordered but never returned.
--Show ProductID, ProductName, and total order quantity.

SELECT 
    p.ProductID, 
    p.Name AS ProductName, 
    SUM(sod.Quantity) AS TotalOrderQuantity
FROM Product p
JOIN SalesOrderDetail sod ON p.ProductID = sod.ProductID
LEFT JOIN ReturnDetail rd ON sod.ProductID = rd.ProductID
WHERE rd.ProductID IS NULL
GROUP BY p.ProductID, p.Name;


--Q4. For each category, find the most expensive product.
--Display CategoryID, CategoryName, ProductName, and Price. Use a subquery to get the max price per category.

SELECT 
    c.CategoryID, 
    c.Name AS CategoryName, 
    p.Name AS ProductName, 
    p.Price
FROM Category c
JOIN Product p ON c.CategoryID = p.CategoryID
WHERE p.Price = (
    -- Subquery to find the max price for the current category
    SELECT MAX(Price) 
    FROM Product p2 
    WHERE p2.CategoryID = p.CategoryID
)
ORDER BY c.CategoryID;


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
FROM dbo.SalesOrder so
JOIN dbo.Customer c ON so.CustomerID = c.CustomerID
JOIN dbo.SalesOrderDetail sod ON so.OrderID = sod.OrderID
JOIN dbo.Product p ON sod.ProductID = p.ProductID
JOIN dbo.Category cat ON p.CategoryID = cat.CategoryID
JOIN dbo.Manufacturer m ON p.ManufacturerID = m.ManufacturerID
ORDER BY so.OrderID;

--Q6. Find all shipments with details of warehouse, manager, and products shipped.
--Display:
--ShipmentID, WarehouseName, ManagerName, ProductName, QuantityShipped, and TrackingNumber.

SELECT 
    S.ShipmentID,
    L.Name AS WarehouseName,
    E.Name AS ManagerName,
    P.Name AS ProductName,
    SD.Quantity AS QuantityShipped,
    S.TrackingNumber
FROM dbo.Shipment S
JOIN dbo.Warehouse W ON S.WarehouseID = W.WarehouseID
JOIN dbo.Location L ON W.LocationID = L.LocationID
JOIN dbo.Employee E ON W.ManagerID = E.EmployeeID
JOIN dbo.ShipmentDetail SD ON S.ShipmentID = SD.ShipmentID
JOIN dbo.Product P ON SD.ProductID = P.ProductID
ORDER BY S.ShipmentID;

--Q7. Find the top 3 highest-value orders per customer using RANK(). 
--Display CustomerID, CustomerName, OrderID, and TotalAmount.

WITH RankedOrders AS (
    SELECT 
        c.CustomerID, 
        c.Name AS CustomerName, 
        so.OrderID, 
        so.TotalAmount,
        RANK() OVER (PARTITION BY c.CustomerID ORDER BY so.TotalAmount DESC) as OrderRank
    FROM dbo.Customer c
    JOIN dbo.SalesOrder so ON c.CustomerID = so.CustomerID
)
SELECT 
    CustomerID, 
    CustomerName, 
    OrderID, 
    TotalAmount
FROM RankedOrders
WHERE OrderRank <= 3
ORDER BY CustomerID, TotalAmount DESC;

--Q8. For each product, show its sales history with the previous and next sales quantities (based on order date). 
--Display ProductID, ProductName, OrderID, OrderDate, Quantity, PrevQuantity, and NextQuantity.

SELECT 
    p.ProductID, 
    p.Name AS ProductName, 
    so.OrderID, 
    so.OrderDate, 
    sod.Quantity,
    -- Get the quantity from the previous order for this specific product
    LAG(sod.Quantity) OVER (PARTITION BY p.ProductID ORDER BY so.OrderDate, so.OrderID) AS PrevQuantity,
    -- Get the quantity from the next order for this specific product
    LEAD(sod.Quantity) OVER (PARTITION BY p.ProductID ORDER BY so.OrderDate, so.OrderID) AS NextQuantity
FROM dbo.Product p
JOIN dbo.SalesOrderDetail sod ON p.ProductID = sod.ProductID
JOIN dbo.SalesOrder so ON sod.OrderID = so.OrderID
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
FROM dbo.Customer c
LEFT JOIN dbo.SalesOrder so ON c.CustomerID = so.CustomerID
GROUP BY c.CustomerID, c.Name;
GO

-- View all summary data
SELECT * FROM vw_CustomerOrderSummary;

--Q10. Write a stored procedure sp_GetSupplierSales that takes a SupplierID as input and returns the total sales amount for 
--all products supplied by that supplier.

CREATE PROCEDURE sp_GetSupplierSales
    @SupplierID INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        m.ManufacturerID AS SupplierID,
        m.Name AS SupplierName,
        ISNULL(SUM(sod.Quantity * sod.UnitPrice), 0) AS TotalSalesAmount
    FROM dbo.Manufacturer m
    JOIN dbo.Product p ON m.ManufacturerID = p.ManufacturerID
    JOIN dbo.SalesOrderDetail sod ON p.ProductID = sod.ProductID
    WHERE m.ManufacturerID = @SupplierID
    GROUP BY m.ManufacturerID, m.Name;
END;
GO

EXEC sp_GetSupplierSales @SupplierID=10;