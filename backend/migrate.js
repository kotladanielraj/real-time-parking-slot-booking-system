const { MongoClient } = require('mongodb');

const LOCAL_URI = "mongodb://localhost:27017/smartparking";
const ATLAS_URI = "mongodb://danielraj:Danielraj123@ac-rzzbz9j-shard-00-00.dk7f6dy.mongodb.net:27017,ac-rzzbz9j-shard-00-01.dk7f6dy.mongodb.net:27017,ac-rzzbz9j-shard-00-02.dk7f6dy.mongodb.net:27017/smartparking?ssl=true&replicaSet=atlas-aw2ec8-shard-0&authSource=admin&retryWrites=true&w=majority";

async function migrateData() {
    let localClient, atlasClient;
    try {
        console.log("Connecting to Local MongoDB...");
        localClient = await MongoClient.connect(LOCAL_URI);
        const localDb = localClient.db();
        console.log("✅ Connected to Local MongoDB!");

        console.log("Connecting to Atlas MongoDB (If this hangs, your IP is likely blocked by Atlas)...");
        atlasClient = await MongoClient.connect(ATLAS_URI);
        const atlasDb = atlasClient.db();
        console.log("✅ Connected to Atlas MongoDB!");

        // Target collections to migrate based on models
        const collections = ['parkingslots', 'vehicles'];

        for (const collectionName of collections) {
            console.log(`\nProcessing collection: ${collectionName}...`);
            const localCollection = localDb.collection(collectionName);
            const atlasCollection = atlasDb.collection(collectionName);

            const documents = await localCollection.find({}).toArray();
            console.log(`Found ${documents.length} documents locally.`);

            if (documents.length > 0) {
                console.log("Clearing existing data in Atlas for this collection...");
                await atlasCollection.deleteMany({});
                
                console.log("Inserting data into Atlas...");
                await atlasCollection.insertMany(documents);
                console.log(`✅ Successfully migrated ${documents.length} documents for ${collectionName}.`);
            } else {
                console.log(`Skipping ${collectionName} as it is empty locally.`);
            }
        }

        console.log("\n🎉 All data successfully migrated from Local to Atlas!");
    } catch (error) {
        console.error("❌ Error during migration:", error.message);
    } finally {
        if (localClient) await localClient.close();
        if (atlasClient) await atlasClient.close();
        process.exit(0);
    }
}

migrateData();
