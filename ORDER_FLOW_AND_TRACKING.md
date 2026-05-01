# Food Express Order & Live Tracking Flow

This document details the exact sequence of events, data transitions, and real-time tracking mechanics implemented in the **Food Express** application. It spans the Customer, Restaurant, and Rider modules.

---

## 1. Complete Order Lifecycle Flow (State Machine)

The `OrderStatus` enum defines the continuous lifecycle of an order:
`pending` ➔ `accepted` ➔ `preparing` ➔ `readyForPickup` ➔ `outForDelivery` ➔ `delivered` (or `cancelled`).

```mermaid
graph TD
    A[Customer Places Order] -->|Status: pending| B(Restaurant Dashboard)
    B -->|Restaurant Accepts| C[Status: accepted]
    C -->|Restaurant Prepares| D[Status: preparing]
    D -->|Restaurant Marks Ready| E[Status: readyForPickup]
    E -->|Rider Accepts Order| F[Status: outForDelivery]
    F -->|Rider Delivers| G[Status: delivered]
    
    B -->|Restaurant/Customer Cancels| H[Status: cancelled]
```

---

## 2. Step-by-Step Flow Details

### Phase 1: Customer Places Order
1. **Cart Submission**: The customer adds menu items, includes delivery address, payment method (e.g., Cash on Delivery or Card), and submits the order.
2. **Firestore Creation**: The order is stored in the `orders` collection with:
   - Initial status: `OrderStatus.pending`.
   - Creation Timestamp: `createdAt`.
   - Live fields: `riderLatitude` and `riderLongitude` (initially null).
3. **Trigger Notification**: Once the order is submitted, the restaurant receives a real-time stream update about the new order.

### Phase 2: Restaurant Processes Order
1. **Order Reception**: The restaurant sees the new pending order on their dashboard through the `restaurantOrdersProvider`.
2. **Accepting & Preparing**: 
   - The restaurant updates the status to `OrderStatus.accepted`. This triggers the available orders pool for riders.
   - The restaurant can then transition to `OrderStatus.preparing`.
3. **Ready for Delivery**: Once the food is cooked, the restaurant transitions the order to `OrderStatus.readyForPickup`.

### Phase 3: Rider Assignment & Acceptance
1. **Rider Notification & Available Orders**: Available riders view a stream of nearby unassigned orders via `availableOrdersProvider` where status is either `accepted`, `preparing`, or `readyForPickup` and `riderId` is null.
2. **Rider Acceptance**:
   - The rider selects an available order and accepts it.
   - The system calls `assignRiderToOrder`, linking the rider's UID (`riderId`) to the order document and updates status.
3. **Out for Delivery**: When the rider picks up the food from the restaurant, the order transitions to `OrderStatus.outForDelivery`.

### Phase 4: Real-Time Location Tracking ("Customer's Eye on the Order")
1. **Rider Location Streaming**:
   - As the rider moves towards the customer's location, the Rider App initializes high-frequency updates via `Geolocator.getPositionStream`.
   - The rider's background/foreground location updates are written via `_updateLocationInFirestore` in `TrackingService`.
   - Updates are saved to both:
     - **The order document**: `riderLatitude` and `riderLongitude`.
     - **The `live_locations` collection**: High-frequency real-time updates for optimal accuracy.
2. **Customer Visual Interface (Map View)**:
   - The Customer uses `orderStreamProvider` and `riderLocationStreamProvider` to watch the movement of the rider.
   - The app reads the updated `latitude` and `longitude` fields in real-time.
   - A marker for the rider animates and moves smoothly along the map using current tracking coordinates.
   - Map route polyline is displayed between the rider's moving marker and the customer's saved delivery destination.

---

## 3. Real-Time Providers & Methods (Implementation References)

Below are the core classes and providers that power this tracking flow:

| Provider/Method | Module | Purpose |
| --- | --- | --- |
| `placeOrder(OrderModel)` | Customer / Core | Saves the customer order to Firestore. |
| `restaurantOrdersProvider` | Restaurant | Streams real-time orders for a specific restaurant. |
| `availableOrdersProvider` | Rider | Streams unassigned orders available for any rider to accept. |
| `assignRiderToOrder` | Rider | Binds a rider's ID to the order when they accept it. |
| `riderLocationStreamProvider` | Customer | Streams real-time coordinates of the rider from `live_locations`. |
| `orderStreamProvider` | Customer | Streams status, payment info, and ETA changes directly to the customer. |
