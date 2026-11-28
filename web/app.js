/* ==================================================
   VNPT Monitor Core v7.0
================================================== */

const API="/cgi-bin/dashboard.sh";
const HEALTH="/cgi-bin/health.sh";
const HISTORY="/cgi-bin/history.sh";
const SERVICE_QUALITY="/cgi-bin/service-quality.sh";
const EVENTS="/cgi-bin/events.sh";

const REFRESH=5000;

const $=id=>document.getElementById(id);

function setText(id,v){
  const e=$(id);
  if(e) e.textContent=(v===undefined||v===null||v==="")?"--":v;
}

function setStatus(id,s){
  const e=$(id);
  if(!e) return;

  s=(s||"").toUpperCase();

  e.textContent=s||"--";
  e.className="status";

  if(s==="OK"||s==="RUNNING")
    e.classList.add("ok");
  else if(s==="WARNING"||s==="STALE")
    e.classList.add("warning");
  else if(s==="ERROR"||s==="STOPPED")
    e.classList.add("error");
  else
    e.classList.add("unknown");
}

function setBar(id,val,max){
  const e=$(id);
  if(!e) return;

  let p=Math.max(0,Math.min(100,(Number(val)||0)/(max||100)*100));

  e.style.width=p+"%";

  if(p<70)
    e.style.background="#21c45d";
  else if(p<85)
    e.style.background="#f7b500";
  else
    e.style.background="#ef5350";
}

function uptime(sec){
  sec=parseInt(sec||0,10);

  const d=Math.floor(sec/86400);
  sec%=86400;

  const h=Math.floor(sec/3600);
  sec%=3600;

  const m=Math.floor(sec/60);

  return `${d}d ${h}h ${m}m`;
}

async function loadDashboard(){

  const r=await fetch(API+"?_="+Date.now(),{
    cache:"no-store"
  });

  if(!r.ok)
    throw new Error("dashboard");

  const d=await r.json();

  setStatus("internetStatus",d.internet?.status);
  setStatus("wifiStatus",d.wifi?.status);
  setStatus("systemStatus","OK");

  setText("internetPing",(d.internet?.ping?.latency??"--")+" ms");
  setText("pingLatency",(d.internet?.ping?.latency??"--")+" ms");
  setText("pingJitter",(d.internet?.ping?.jitter??"--")+" ms");
  setText("pingLoss",(d.internet?.ping?.loss??"--")+" %");

  setText("gatewayLatency",(d.internet?.gateway?.latency??"--")+" ms");

  setStatus("dnsStatus",d.internet?.dns?.status);
  setStatus("httpStatus",d.internet?.http?.status);

  setText("wifiSSID",d.wifi?.ssid);
  setText("wifiSSID2",d.wifi?.ssid);
  setText("wifiInterface",d.wifi?.interface);
  setText("wifiChannel",d.wifi?.channel);
  setText("wifiFrequency",(d.wifi?.frequency??"--")+" MHz");
  setText("wifiTX",(d.wifi?.tx_rate??"--")+" Mbps");
  setText("wifiRX",(d.wifi?.rx_rate??"--")+" Mbps");
  setText("wifiNoise",(d.wifi?.noise??"--")+" dBm");

  setText("hostname",d.system?.hostname);
  setText("kernel",d.system?.kernel);

  setText(
    "cpuLoad",
    `${d.system?.cpu?.load1} / ${d.system?.cpu?.load5} / ${d.system?.cpu?.load15}`
  );

  setText(
    "memoryUsage",
    `${d.system?.memory?.usage}%`
  );

  setText(
    "memoryUsage2",
    `${d.system?.memory?.used}/${d.system?.memory?.total} MB (${d.system?.memory?.usage}%)`
  );

  setText("uptime",uptime(d.system?.uptime));
  setText("timestamp",d.timestamp||"--");
  /* ===== Performance ===== */

setStatus("perfStatus",d.performance?.status);

setStatus(
  "perfPingLevel",
  d.performance?.ping?.level
);

setStatus(
  "perfGatewayLevel",
  d.performance?.gateway?.level
);

setStatus(
  "perfWifiLevel",
  d.performance?.wifi?.level
);

setText(
  "perfPingLatency",
  (d.performance?.ping?.latency ?? "--")+" ms"
);

setText(
  "perfPingJitter",
  (d.performance?.ping?.jitter ?? "--")+" ms"
);

setText(
  "perfPingLoss",
  (d.performance?.ping?.loss ?? "--")+" %"
);

setText(
  "perfGatewayLatency",
  (d.performance?.gateway?.latency ?? "--")+" ms"
);

setText(
  "perfGatewayJitter",
  (d.performance?.gateway?.jitter ?? "--")+" ms"
);

setText(
  "perfGatewayLoss",
  (d.performance?.gateway?.loss ?? "--")+" %"
);

setText(
  "perfWifiTX",
  (d.performance?.wifi?.tx_rate ?? "--")+" Mbps"
);

setText(
  "perfWifiRX",
  (d.performance?.wifi?.rx_rate ?? "--")+" Mbps"
);

setText(
  "perfWifiNoise",
  (d.performance?.wifi?.noise ?? "--")+" dBm"
);

  setBar("cpuBar",(Number(d.system?.cpu?.load1)||0)*100,100);
  setBar("ramBar",Number(d.system?.memory?.usage)||0,100);

  setBar("pingBar",Number(d.internet?.ping?.latency)||0,200);
  setBar("jitterBar",Number(d.internet?.ping?.jitter)||0,50);
  setBar("lossBar",Number(d.internet?.ping?.loss)||0,10);

}
/* ==================================================
   HISTORY CHART
   ================================================== */

function drawHistoryChart(id, series, unit, maxValue){

    const canvas=$(id);

    if(!canvas)
        return;

    const ctx=canvas.getContext("2d");

    const rect=canvas.getBoundingClientRect();

    const width=Math.max(300,Math.floor(rect.width));
    const height=180;

    const dpr=window.devicePixelRatio||1;

    canvas.width=width*dpr;
    canvas.height=height*dpr;

    ctx.setTransform(dpr,0,0,dpr,0,0);

    ctx.clearRect(0,0,width,height);

    if(!Array.isArray(series)||series.length===0){

        ctx.fillStyle="#8fa3b8";
        ctx.font="12px Arial";
        ctx.fillText("No history data",20,30);

        return;
    }

    const values=series
        .map(p=>Number(p.v))
        .filter(v=>Number.isFinite(v));

    if(values.length===0)
        return;

    const min=Math.min(...values);
    const actualMax=Math.max(...values);

    let top=maxValue||actualMax;

    if(top<=0)
        top=1;

    if(actualMax>top)
        top=actualMax;

    const left=45;
    const right=12;
    const topPad=12;
    const bottom=25;

    const chartWidth=width-left-right;
    const chartHeight=height-topPad-bottom;

    /* GRID */

    ctx.strokeStyle="#29435f";
    ctx.lineWidth=1;

    for(let i=0;i<=4;i++){

        const y=
            topPad+
            chartHeight*(i/4);

        ctx.beginPath();
        ctx.moveTo(left,y);
        ctx.lineTo(width-right,y);
        ctx.stroke();

    }

    /* Y LABEL */

    ctx.fillStyle="#8fa3b8";
    ctx.font="10px Arial";

    for(let i=0;i<=4;i++){

        const value=
            top-
            (top*i/4);

        const y=
            topPad+
            chartHeight*(i/4);

        ctx.fillText(
            value.toFixed(unit==="%" ? 0 : 1),
            3,
            y+3
        );
    }

    /* LINE */

    ctx.beginPath();

    series.forEach((p,i)=>{

        const value=Number(p.v);

        if(!Number.isFinite(value))
            return;

        const x=
            left+
            (i/(series.length-1||1))*chartWidth;

        const y=
            topPad+
            chartHeight-
            (value/top)*chartHeight;

        if(i===0)
            ctx.moveTo(x,y);
        else
            ctx.lineTo(x,y);

    });

    ctx.strokeStyle="#00bfff";
    ctx.lineWidth=2;
    ctx.stroke();

    /* LAST VALUE */

    const last=series[series.length-1];

    if(last){

        const value=Number(last.v);

        if(Number.isFinite(value)){

            const x=
                left+
                chartWidth;

            const y=
                topPad+
                chartHeight-
                (value/top)*chartHeight;

            ctx.beginPath();
            ctx.arc(x,y,3,0,Math.PI*2);

            ctx.fillStyle="#00bfff";
            ctx.fill();

            ctx.fillStyle="#ffffff";
            ctx.font="11px Arial";

            ctx.fillText(
                value.toFixed(unit==="%" ? 1 : 1)+" "+unit,
                Math.max(left,x-70),
                Math.max(12,y-8)
            );
        }
    }
}


async function loadHistory(){

    const limit=
        $("historyLimit")
        ? $("historyLimit").value
        : "100";

    const r=await fetch(
        HISTORY+"?mode=series&limit="+limit+"&_="+Date.now(),
        {
            cache:"no-store"
        }
    );

    if(!r.ok)
        throw new Error("history");

    const h=await r.json();

    setText(
        "historyRecords",
        (h.records??0)+" records"
    );

    drawHistoryChart(
        "historyPing",
        h.ping,
        "ms",
        200
    );

    drawHistoryChart(
        "historyJitter",
        h.jitter,
        "ms",
        50
    );

    drawHistoryChart(
        "historyLoss",
        h.loss,
        "%",
        10
    );

    drawHistoryChart(
        "historyMemory",
        h.memory,
        "%",
        100
    );

    drawHistoryChart(
        "historyCPU",
        h.cpu,
        "",
        null
    );
}
async function loadStats(){

  const r=await fetch(HISTORY+"?mode=stats&_="+Date.now(),{
    cache:"no-store"
  });

  if(!r.ok)
    throw new Error("stats");

  const s=await r.json();

  console.log("History Stats",s);

}
async function loadEvents(){

const r=await fetch(EVENTS+"?_="+Date.now(),{
  cache:"no-store"
});

if(!r.ok)
  throw new Error("events");

const data=await r.json();

const container=$("eventsList");

if(!container)
  return;

let events=Array.isArray(data.events)
  ? data.events
  : [];

if(events.length===0){

  container.innerHTML=
    '<div class="events-empty">No events</div>';

  return;
}

events=events.slice().reverse();

events=events.slice(0,8);

container.innerHTML=events
.map(e=>{

  const severity=
    (e.severity||"UNKNOWN").toUpperCase();

  const status=
    (e.status||"UNKNOWN").toUpperCase();

  let severityClass="unknown";
  let statusClass="unknown";

  if(severity==="ERROR")
    severityClass="error";
  else if(severity==="WARNING")
    severityClass="warning";
  else if(severity==="INFO")
    severityClass="info";

  if(status==="ACTIVE")
    statusClass="active";
  else if(status==="RECOVERED")
    statusClass="recovered";

  let time=e.timestamp||"--";

  if(time.length>=19)
    time=time.substring(11,19);

  let message=e.message||"--";

  if(message.length>55)
    message=message.substring(0,55)+"...";

  return `
    <div class="event-row">

      <div class="event-time">
        ${time}
      </div>

      <div class="event-type">
        ${e.type||"--"}
      </div>

      <div>
        <span class="event-badge ${severityClass}">
          ${severity}
        </span>
      </div>

      <div>
        <span class="event-badge ${statusClass}">
          ${status}
        </span>
      </div>

      <div class="event-message">
        ${message}
      </div>

    </div>
  `;

})
.join("");

}
async function loadHealth(){

  const r=await fetch(HEALTH+"?_="+Date.now(),{
    cache:"no-store"
  });

  if(!r.ok)
    throw new Error("health");

  const h=await r.json();

  /* ===== Collector (tuong th ch phi n b?n cu) ===== */

  if(h.collector!==undefined)
    setStatus("collectorStatus",h.collector);

  if(h.dashboard_age!==undefined)
    setText(
      "dashboardAge",
      (h.dashboard_age??"--")+" sec"
    );

  /* ===== Daemon ===== */

  if(h.daemon){

    setStatus(
      "daemonStatus",
      h.daemon.status
    );

    setText(
      "daemonPid",
      h.daemon.pid && h.daemon.pid!==""
        ? h.daemon.pid
        : "-"
    );

    setText(
      "heartbeatAge",
      (h.daemon.heartbeat_age??"--")+" sec"
    );

  }

  /* ===== History ===== */

  if(h.history){

    setText(
      "historyRows",
      h.history.rows??"--"
    );

    let size=Number(h.history.size??0);

    if(size>=1024*1024){

      setText(
        "historySize",
        (size/1024/1024).toFixed(2)+" MB"
      );

    }else{

      setText(
        "historySize",
        (size/1024).toFixed(1)+" KB"
      );

    }

  }

}
async function refresh(){

  try{

    await Promise.all([
      loadDashboard(),
      loadHistory(),
      loadServiceQuality()
    ]);

  }
  catch(err){

    console.error(err);

  }

}
const historyLimit=$("historyLimit");

if(historyLimit){

    historyLimit.addEventListener(
        "change",
        loadHistory
    );

}
refresh();

setInterval(refresh,REFRESH);
async function loadServiceQuality(){

    try{

        const r = await fetch(SERVICE_QUALITY + "?t=" + Date.now(), {
            cache: "no-store"
        });

        if(!r.ok){
            throw new Error("HTTP " + r.status);
        }

        const d = await r.json();

        const set = (id, value) => {
            const el = document.getElementById(id);
            if(el) el.textContent = value ?? "--";
        };

        set("sqScore", d.score);
        set("sqStatus", d.status);
        set("sqOverallStatus", d.trang_thai_tong);

        const scoreStatus = (score) => {

    const n = Number(score);

    if(!Number.isFinite(n)) return "--";

    if(n >= 90) return "TỐT";
    if(n >= 75) return "KHÁ";
    if(n >= 60) return "TRUNG BÌNH";

    return "KÉM";
};

set("sqDomesticScore", d.domestic?.score);

set(
    "sqDomesticStatus",
    d.domestic?.status || scoreStatus(d.domestic?.score)
);

set("sqInternationalScore", d.international?.score);

set(
    "sqInternationalStatus",
    d.international?.status || scoreStatus(d.international?.score)
);

        set("sqDomesticLatency",
            d.domestic?.latency ? d.domestic.latency + " ms" : "--");

        set("sqInternationalLatency",
            d.international?.latency ? d.international.latency + " ms" : "--");

        set("sqLatencySpread",
            d.analysis?.latency_spread
                ? d.analysis.latency_spread + " ms"
                : "--");

        const domesticLoss = Number(d.domestic?.loss || 0);
        const internationalLoss = Number(d.international?.loss || 0);

        set(
            "sqLoss",
            domesticLoss + "% / " + internationalLoss + "%"
        );

        set(
            "sqRouteDivergence",
            d.analysis?.route_divergence || "--"
        );

        set(
            "sqRouteLevel",
            d.analysis?.route_level || "--"
        );

        set(
            "sqBestService",
            d.best_service || "--"
        );

        set(
            "sqWorstService",
            d.worst_service || "--"
        );

        set(
            "sqMessage",
            d.analysis?.message || "--"
        );

        const tbody = document.getElementById("sqServicesBody");

        if(!tbody) return;

        tbody.innerHTML = "";

        if(!Array.isArray(d.services) || d.services.length === 0){

            tbody.innerHTML =
    '<tr><td colspan="8">Không có dữ liệu</td></tr>';

            return;
        }

        d.services.forEach(s => {

            const tr = document.createElement("tr");

            tr.innerHTML = `
    <td>${s.name || "--"}</td>
    <td>${s.group || "--"}</td>
    <td>${s.uplink || "--"}</td>
    <td>${s.icmp_status === "UNAVAILABLE" ? "--" : (s.latency || "--") + " ms"}</td>
    <td>${s.icmp_status === "UNAVAILABLE" ? "--" : (s.jitter || "--") + " ms"}</td>
    <td>${s.icmp_status === "UNAVAILABLE" ? "--" : (s.loss || "--") + "%"}</td>
    <td>${s.icmp_status === "UNAVAILABLE" ? "--" : (s.score ?? "--")}</td>
    <td>${s.icmp_status === "UNAVAILABLE" && s.https_status === "OK" ? "HTTPS OK" : (s.status || "--")}<small style="display:block;opacity:.75;">ICMP: ${s.icmp_status === "UNAVAILABLE" ? "Không khả dụng" : (s.icmp_status || "--")} · HTTPS: ${s.https_status === "NOT_CHECKED" ? "Chưa kiểm tra" : (s.https_status || "--")}</small></td>
`;

            tbody.appendChild(tr);
        });

    }catch(e){

        console.error("Service Quality:", e);

        const el = document.getElementById("sqMessage");

        if(el){
            el.textContent = "Không thể tải dữ liệu Service Quality";
        }
    }
}