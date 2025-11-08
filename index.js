
require('dotenv').config();
const express = require('express');
const helmet = require('helmet');
const cors = require('cors');
const morgan = require('morgan');
const rateLimit = require('express-rate-limit');
const mongoose = require('mongoose');
const admin = require('firebase-admin');
const fs = require('fs');
const cron = require('node-cron');
const { resolveMatchJob } = require('./jobs/resolveMatchJob');

const app = express();
app.use(helmet());
app.use(cors());
app.use(express.json());
app.use(morgan('combined'));
const limiter = rateLimit({ windowMs: Number(process.env.RATE_LIMIT_WINDOW_MS||60000), max: Number(process.env.RATE_LIMIT_MAX||100) });
app.use(limiter);

const svcPath = process.env.FIREBASE_SERVICE_ACCOUNT_PATH || './serviceAccountKey.json';
if (fs.existsSync(svcPath)) admin.initializeApp({ credential: admin.credential.cert(require(svcPath)) });

mongoose.connect(process.env.MONGODB_URI || 'mongodb://localhost:27017/playbet', { useNewUrlParser: true, useUnifiedTopology: true })
  .then(()=> console.log('MongoDB connected'))
  .catch(err => { console.error('MongoDB error', err); process.exit(1); });

require('./models/User');
require('./models/Match');
require('./models/Bet');
require('./models/Log');

app.use('/api/auth', require('./routes/authRoutes'));
app.use('/api/matches', require('./routes/matchRoutes'));
app.use('/api/predictions', require('./routes/predictionRoutes'));
app.use('/api/admin', require('./routes/adminRoutes'));

app.get('/health', (req,res)=> res.json({ ok:true }));

const PORT = process.env.PORT || 4000;
app.listen(PORT, ()=> console.log('Play-Bet Free backend on', PORT));

const schedule = process.env.CRON_RESOLVE_SCHEDULE || '*/5 * * * *';
cron.schedule(schedule, async ()=> { console.log('Running scheduled resolve job...'); try{ await resolveMatchJob(); }catch(e){console.error(e);} });
