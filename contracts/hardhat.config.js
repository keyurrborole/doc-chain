require("@nomicfoundation/hardhat-toolbox");
require("dotenv").config();

const networks = {
  localhost: {
    url: "http://127.0.0.1:8545",
  },
};

if (process.env.PRIVATE_KEY) {
  networks.amoy = {
    url: "https://rpc-amoy.polygon.technology/",
    accounts: [process.env.PRIVATE_KEY],
    chainId: 80002,
  };
}

module.exports = {
  solidity: "0.8.28",
  networks,
};
