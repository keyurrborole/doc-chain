const hre = require("hardhat");

async function main() {
  const factory = await hre.ethers.getContractFactory("DocumentVerifier");
  const contract = await factory.deploy();
  await contract.waitForDeployment();
  const address = await contract.getAddress();

  console.log("DOCUMENT_VERIFIER_ADDRESS=" + address);
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
