import React from 'react';
import AddSlotForm from '../components/AddSlotForm/AddSlotForm';
import SlotList from '../components/SlotList/SlotList';
import ParkRemoveVehicle from '../components/ParkRemoveVehicle/ParkRemoveVehicle';
import OutputPanel from '../components/OutputPanel/OutputPanel';

const Home = () => {
  return (
    <div className="App">
      {/* Header */}
      <header className="header">
        <h1>🚗 Smart Parking Slot Booking Sytem</h1>
        <p>Parking slot management and allocation system</p>
      </header>

      {/* Main Content */}
      <div className="dashboard">
        {/* Left Column - Forms */}
        <div className="left-column">
          <AddSlotForm />
          <ParkRemoveVehicle />
        </div>

        {/* Right Column - Display */}
        <div className="right-column">
          <SlotList />
          <OutputPanel />
        </div>
      </div>

      {/* Footer */}
      <footer className="footer">
        <p>• Smart Parking System v1.0 • Automated Slot Allocation </p>
      </footer>
    </div>
  );
};

export default Home;