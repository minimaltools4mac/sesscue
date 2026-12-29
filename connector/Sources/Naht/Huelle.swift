import Foundation

/// Was jede Seite auf dem Gerät zusätzlich bekommt: den Rückweg, das Wischen, den Hinweis bei fehlender Verbindung und die Schwarzfläche.
public enum Huelle {
    /// Vorsatz der Konsolenzeilen, mit denen die Seite etwas meldet; danach folgt JSON.
    public static let vorsatz = "ANZEIGE:"

    /// Lebenszeichen, alle 5 Sekunden. `dunkel`: Die Mac-Bildschirme sind aus.
    public static func puls(dunkel: Bool) -> String { "window.__anzeige&&__anzeige.puls(\(dunkel))" }

    /// Hält zuerst alle Uhren der vorigen Seite an: Sie liefen nach `document.open` weiter (am iPhone gemessen).
    /// Nur Mittel, die Safari auf iOS 9.3 kennt. Zählt eigene Sekunden statt der Uhr: Im Hintergrund steht die Seite still.
    public static var skript: String { """
    (function(){
    var w=window,n=setTimeout(function(){},0);while(n>0){clearTimeout(n);clearInterval(n);n--;}
    w.webkit=w.webkit||{};
    var weg={connector:{postMessage:function(n){console.log('\(vorsatz)'+JSON.stringify(n));}}};
    try{w.webkit.messageHandlers=weg;}catch(e){}
    function flaeche(z){var e=document.createElement('div');e.style.cssText='display:none;position:fixed;left:0;top:0;right:0;bottom:0;background:#000;z-index:'+z;document.documentElement.appendChild(e);return e;}
    var hinweis=flaeche(2147483646),schwarz=flaeche(2147483647),still=0;
    var text=document.createElement('div');
    text.style.cssText='position:absolute;left:0;right:0;top:42%;padding:0 20px;text-align:center;color:#a3acb7;font:600 26px -apple-system,"Helvetica Neue",sans-serif';
    text.textContent=\(jsText(t("Keine Verbindung zum Mac", "No Connection to the Mac")));hinweis.appendChild(text);
    var ich=w.__anzeige={puls:function(dunkel){still=0;hinweis.style.display='none';schwarz.style.display=dunkel?'block':'none';}
    };
    /* Kurz und klar seitlich: zum Nachbarprogramm. Nicht auf Schwarz, und nie die Hülle einer vorigen Seite */
    var von=null;
    w.addEventListener('touchstart',function(e){var t=e.touches;von=t.length===1?{x:t[0].clientX,y:t[0].clientY,z:new Date().getTime()}:null;},false);
    w.addEventListener('touchend',function(e){
      var v=von,t=e.changedTouches[0];von=null;
      if(!v||w.__anzeige!==ich||schwarz.style.display==='block'||new Date().getTime()-v.z>800)return;
      var x=t.clientX-v.x,y=t.clientY-v.y;
      if(Math.abs(x)>=80&&Math.abs(x)>2*Math.abs(y))weg.connector.postMessage({connector:x<0?'next':'previous'});
    },false);
    setInterval(function(){still++;if(still>=15)hinweis.style.display='block';},1000);
    })();
    """ }

    /// Seite, solange kein Programm verbunden ist.
    public static var leer: String {
        "<!doctype html><html><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\"></head>"
        + "<body style=\"margin:0;background:#0b0d10;color:#a3acb7;font:600 26px -apple-system,sans-serif;text-align:center\"><p style=\"margin-top:40vh\">"
        + t("Kein Programm verbunden", "No App Connected") + "</p></body></html>"
    }
}
