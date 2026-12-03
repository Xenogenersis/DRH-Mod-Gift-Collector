
package mods.gift_collector;

import mods.api.Context;
import mods.api.Mod;
import account.GiftInfo;
import town.HomeState;
import brain.stateMachine.State;
import brain.stateMachine.StateMachine;
import stateMachine.mainStateMachine.LoadingScreenState;

class Main extends Mod {

    // ========================================
    // CONFIGURATION
    // ========================================

    // Item IDs
    private static inline var HEALTH_BOMB_ID:Int = 60001;
    private static inline var HEALTH_SHOT_ID:Int = 70016;
    private static inline var MANA_SHOT_ID:Int = 70017;

    // Gift offer IDs
    private static inline var HEALTH_BOMB_OFFER:Int = 51301;
    private static inline var HEALTH_SHOT_OFFER:Int = 51399;
    private static inline var MANA_SHOT_OFFER:Int = 51398;

    // Maximum inventory amount
    private static inline var MAX_ITEM_AMOUNT:Int = 99;



    // ========================================
    // VARIABLES
    // ========================================

    private var context:Context;

    private var savedGiftAlertUp:Dynamic;
    private var savedGiftAlertOver:Dynamic;
    private var currentHomeState:HomeState;

    private var savedGiftAlertUpParent:Dynamic;
    private var savedGiftAlertOverParent:Dynamic;

    private var hideGiftAlert;
    private var acceptHealthBomb;
    private var acceptHealthShot;
    private var acceptManaShot;
    private var giftMode;

    private var pendingGiftIds:Array<{id:String, timestamp:Float}> = [];


    // ========================================
    // INIT
    // ========================================

    override public function init(context:Context):Void {

        this.context = context;

        this.hideGiftAlert = context.settings.flag(
            "hide_gift_alert",
            "Hide gift alert",
            "Hide the gift notification in town.",
            true
        );

        this.acceptHealthBomb = context.settings.flag(
            "accept_health_bomb",
            "Accept Health Bomb",
            "Automatically accept Health Bomb gifts.",
            true
        );

        this.acceptHealthShot = context.settings.flag(
            "accept_health_shot",
            "Accept Health Shot",
            "Automatically accept Health Shot gifts.",
            true
        );

        this.acceptManaShot = context.settings.flag(
            "accept_mana_shot",
            "Accept Mana Shot",
            "Automatically accept Mana Shot gifts.",
            true
        );

        this.giftMode = context.settings.choice("gift_mode", "AUTO SEND GIFTS",
        "Choose which gifts to send when in loading screen or leaving town.",
        [
            {value: "none", label: "Don't send"},
            {value: Std.string(HEALTH_BOMB_OFFER), label: "Health Bomb"},
            {value: Std.string(HEALTH_SHOT_OFFER), label: "Health Shot"},
            {value: Std.string(MANA_SHOT_OFFER), label: "Mana Shot"}
        ], "none");


        this.hideGiftAlert.onChange(function(enabled:Bool) {
            if (this.currentHomeState != null) {
                updateGiftAlert();
            }
        });


        context.core.onStateEnter(
            function(machine:StateMachine, state:State) {

                if (Std.isOfType(state, LoadingScreenState)) {

                    if (!acceptManaShot.value
                        && !acceptHealthShot.value
                        && !acceptHealthBomb.value)
                        return;

                    var loadingScreenState:LoadingScreenState = cast state;

                    var accountInfo:Dynamic = loadingScreenState.mDBFacade.dbAccountInfo;

                    if (accountInfo == null)
                        return; 

                    // Read local inventory
                    var items:Array<Dynamic> = processInventory(accountInfo);

                    // Only query server if an enabled item has space
                    if (areAllItemsFull(items))
                        return;

                    context.log("server request");      

                    // Fetch updated gifts
                    accountInfo.getGiftData(function() {

                        var gifts:Array<GiftInfo> = getAllGifts(accountInfo);

                        acceptRelevantGifts(accountInfo, items, gifts);
                        sendGiftsToUnsentFriends();
                    });
                }


                if (Std.isOfType(state, HomeState)) {

                    this.currentHomeState = cast state;
                    updateGiftAlert();
                }
            }
        );


        context.core.onStateExit(function(machine:StateMachine, state:State) {

            if (Std.isOfType(state, HomeState)) {
                sendGiftsToUnsentFriends();
                this.currentHomeState = null;
            }
        });

    }
    override public function ready(context:Context):Void { 
        this.context = context;
        var facade:Dynamic = Reflect.getProperty(context.core, "facade");

        if (facade == null) {
            context.log("ERROR: facade is null!");
            return;
        }

        var eventManager:Dynamic = Reflect.getProperty(facade, "eventManager");

        if (eventManager == null) {
            context.log("ERROR: eventManager is null!");
            return;
        }

        eventManager.addEventListener("REFRESH_FRIENDS_EVENT", function(_) {
            sendGiftsToUnsentFriends();
        });
    }      


    // ========================================
    // GIFT ALERT
    // ========================================

    private function updateGiftAlert():Void {

        if (currentHomeState == null)
            return;

        var giftAlertUp:Dynamic = Reflect.field(currentHomeState, "mGiftAlertUp");
        var giftAlertOver:Dynamic = Reflect.field(currentHomeState, "mGiftAlertOver");

        if (hideGiftAlert.value) {

            if (giftAlertUp != null && giftAlertUp.parent != null) {
                savedGiftAlertUp = giftAlertUp;
                savedGiftAlertUpParent = giftAlertUp.parent;
                savedGiftAlertUpParent.removeChild(giftAlertUp);
            }

            if (giftAlertOver != null && giftAlertOver.parent != null) {
                savedGiftAlertOver = giftAlertOver;
                savedGiftAlertOverParent = giftAlertOver.parent;
                savedGiftAlertOverParent.removeChild(giftAlertOver);
            }

        } else {

            if (savedGiftAlertUp != null && savedGiftAlertUpParent != null) {

                if (savedGiftAlertUp.parent == null)
                    savedGiftAlertUpParent.addChild(savedGiftAlertUp);

                savedGiftAlertUp = null;
                savedGiftAlertUpParent = null;
            }

            if (savedGiftAlertOver != null && savedGiftAlertOverParent != null) {

                if (savedGiftAlertOver.parent == null)
                    savedGiftAlertOverParent.addChild(savedGiftAlertOver);

                savedGiftAlertOver = null;
                savedGiftAlertOverParent = null;
            }
        }
    }


    // ========================================
    // ACCEPT RELEVANT GIFTS
    // ========================================

    private function acceptRelevantGifts(accountInfo:Dynamic,items:Array<Dynamic>,gifts:Array<GiftInfo>):Void {

        var itemCounts:Map<Int, Int> = new Map();

        for (item in items) {

            var itemId:Int = Reflect.field(item, "mGMId");
            var count:Int = Reflect.field(item, "mCount");

            itemCounts.set(itemId, count);
        }


        var offers:Map<Int, Int> = new Map();

        if (acceptHealthBomb.value)
            offers.set(HEALTH_BOMB_OFFER, HEALTH_BOMB_ID);

        if (acceptHealthShot.value)
            offers.set(HEALTH_SHOT_OFFER, HEALTH_SHOT_ID);

        if (acceptManaShot.value)
            offers.set(MANA_SHOT_OFFER, MANA_SHOT_ID);


        var acceptNext:Int->Void;

        acceptNext = function(index:Int):Void {

            if (index >= gifts.length)
                return;

            var gift = gifts[index];

            var offerId:Int = gift.offerId;

            if (!offers.exists(offerId)) {
                acceptNext(index + 1);
                return;
            }

            var itemId:Int = offers.get(offerId);

            var count:Int = itemCounts.exists(itemId)
                ? itemCounts.get(itemId)
                : 0;

            if (count >= MAX_ITEM_AMOUNT) {
                acceptNext(index + 1);
                return;
            }

            accountInfo.acceptGift(
                gift.requestId,
                function() {},
                function() {

                    itemCounts.set(itemId, count + 1);

                    context.log("Gift accepted: " + gift.requestId);

                    acceptNext(index + 1);
                }
            );
        };

        acceptNext(0);
    }


    // ========================================
    // INVENTORY
    // ========================================

    private function processInventory(accountInfo:Dynamic):Array<Dynamic> {

        var result:Array<Dynamic> = [];

        if (accountInfo == null)
            return result;

        var inventory:Dynamic = Reflect.getProperty(
            accountInfo,
            "mInventory"
        );

        if (inventory == null)
            return result;

        var stackables:Dynamic = Reflect.getProperty(
            inventory,
            "mStackablesByStackableId"
        );

        if (stackables == null)
            return result;

        var keysToArray = Reflect.field(stackables, "keysToArray");
        var itemFor = Reflect.field(stackables, "itemFor");

        if (keysToArray == null || itemFor == null)
            return result;

        var keys:Array<Dynamic> = cast Reflect.callMethod(
            stackables,
            keysToArray,
            []
        );

        if (keys == null)
            return result;

        for (key in keys) {

            if (key != HEALTH_BOMB_ID
                && key != HEALTH_SHOT_ID
                && key != MANA_SHOT_ID)
                continue;

            var item:Dynamic = Reflect.callMethod(
                stackables,
                itemFor,
                [key]
            );

            if (item == null)
                continue;

            result.push(item);
        }

        return result;
    }


    // ========================================
    // GET ALL GIFTS
    // ========================================

    private function getAllGifts(accountInfo:Dynamic):Array<GiftInfo> {

        var result:Array<GiftInfo> = [];

        if (accountInfo == null)
            return result;

        var gifts:Dynamic = Reflect.getProperty(accountInfo, "gifts");

        if (gifts == null)
            return result;

        var keysToArray:Dynamic = Reflect.field(gifts, "keysToArray");
        var itemFor:Dynamic = Reflect.field(gifts, "itemFor");

        if (keysToArray == null || itemFor == null)
            return result;

        var keys:Dynamic = Reflect.callMethod(
            gifts,
            keysToArray,
            []
        );

        if (keys == null)
            return result;

        var giftKeys:Array<Dynamic> = cast keys;

        for (key in giftKeys) {

            var gift:Dynamic = Reflect.callMethod(
                gifts,
                itemFor,
                [key]
            );

            if (gift == null)
                continue;

            result.push(cast gift);
        }

        return result;
    }


    // ========================================
    // CHECK INVENTORY
    // ========================================

    private function areAllItemsFull(items:Array<Dynamic>):Bool {

        var itemCounts:Map<Int, Int> = new Map();

        for (item in items) {

            var itemId:Int = Reflect.field(item, "mGMId");
            var count:Int = Reflect.field(item, "mCount");

            itemCounts.set(itemId, count);
        }

        if (acceptHealthBomb.value) {

            var count = itemCounts.exists(HEALTH_BOMB_ID)
                ? itemCounts.get(HEALTH_BOMB_ID) : 0;

            if (count < MAX_ITEM_AMOUNT)
                return false;
        }

        if (acceptHealthShot.value) {

            var count = itemCounts.exists(HEALTH_SHOT_ID)
                ? itemCounts.get(HEALTH_SHOT_ID) : 0;

            if (count < MAX_ITEM_AMOUNT)
                return false;
        }

        if (acceptManaShot.value) {

            var count = itemCounts.exists(MANA_SHOT_ID)
                ? itemCounts.get(MANA_SHOT_ID) : 0;

            if (count < MAX_ITEM_AMOUNT)
                return false;
        }

        return true;
    }

    // ========================================
    // Gifting
    // ========================================

    private function sendGiftsToUnsentFriends():Void {
        if (this.giftMode.value == "none")
            return; 

        var offerId:UInt = Std.parseInt(this.giftMode.value); 

        var facade:Dynamic = Reflect.getProperty(context.core, "facade");

        if (facade == null) {
            return;
        }

        var accountInfo:Dynamic = Reflect.getProperty(facade, "dbAccountInfo");

        if (accountInfo == null) {
            return;
        }

        var giftExcludeIds:Array<Dynamic> = cast Reflect.getProperty(accountInfo, "giftExcludeIds");

        if (giftExcludeIds == null){
            return;
        }
            
        giftExcludeIds.sort(function(a, b) {
            return Std.parseInt(Std.string(a)) - Std.parseInt(Std.string(b));
        });

        giftExcludeIds = cleanPendingGiftIds(giftExcludeIds);  
        

        var mFriendsInfo:Dynamic = Reflect.getProperty(accountInfo, "mFriendsInfo");
        var localFriendInfo:Dynamic = Reflect.getProperty(accountInfo, "mLocalFriendInfo");

        if (mFriendsInfo == null || localFriendInfo == null){
            return;
        }

        var localAccountId = Reflect.getProperty(localFriendInfo, "id");

        if (mFriendsInfo == null || localFriendInfo == null){
            return;
        }

        var friendIds:Array<Dynamic> = [];
        var keys:Array<Dynamic> = mFriendsInfo.keysToArray();

        for (key in keys) {
            var friend:Dynamic = mFriendsInfo.itemFor(key);

            if (friend == null)
                continue;

            var friendId = Reflect.getProperty(friend, "id");

            if (friendId == localAccountId)
                continue;

            friendIds.push(friendId);
        }

        friendIds.sort(function(a, b) {
            return Std.parseInt(Std.string(a)) - Std.parseInt(Std.string(b));
        });

        // Friends who are eligible to receive a gift according to the server
        var serverGiftEligibleIds = getIdsMissingFromSecondList(friendIds, giftExcludeIds);

        // Friends who are eligible to receive a gift according to the lokal
        var giftEligibleIds = getIdsMissingFromSecondList(serverGiftEligibleIds,getPendingGiftIds());

        if (giftEligibleIds.length == 0) {
            return;
        }

        var requestIds:Array<ASAny> = [];
        var toIds:Array<ASAny> = [];

        var timestamp = Std.string(Math.ffloor(Date.now().getTime()));

        for (friendId in giftEligibleIds) {
            var id = Std.string(friendId);
            var requestId = "0_" + timestamp + "_" + id;

            requestIds.push(requestId);
            toIds.push(id);
        }

        // Freunde lokal als beschenkt markieren
        accountInfo.giftExcludeIds = giftExcludeIds == null
            ? toIds.copy()
            : giftExcludeIds.concat(toIds);

        addPendingGiftIds(toIds);    

        context.log("Sending gifts to " + toIds.length + " friends.");
        context.log("Request IDs: " + Std.string(requestIds));

        accountInfo.sendGiftData(offerId, requestIds, toIds);
    }

    private function cleanPendingGiftIds(giftExcludeIds:Array<Dynamic>):Array<Dynamic> {
        var now = Date.now().getTime();
        var tenSeconds:Float = 10 * 1000;

        var oneDay:Float = 24* 60 * 60 * 1000;

        pendingGiftIds = pendingGiftIds.filter(function(entry) {
            return now - entry.timestamp < oneDay;
        });

        var serverProcessedGiftIds:Array<Dynamic> = [];

        for (entry in pendingGiftIds) {
            if (now - entry.timestamp > tenSeconds)
                serverProcessedGiftIds.push(entry.id);
        }

        pendingGiftIds = pendingGiftIds.filter(function(entry) {
            return now - entry.timestamp < tenSeconds;
        });

        return mergeArrays(serverProcessedGiftIds, giftExcludeIds);
    }

    private function addPendingGiftIds(ids:Array<Dynamic>):Void {

        var timestamp = Date.now().getTime();
        var pendingIndex = 0;

        for (id in ids) {
            var idString = Std.string(id);
            var idValue = Std.parseInt(idString);

            while (pendingIndex < pendingGiftIds.length &&
                Std.parseInt(pendingGiftIds[pendingIndex].id) < idValue) {
                pendingIndex++;
            }

            if (pendingIndex < pendingGiftIds.length &&
                pendingGiftIds[pendingIndex].id == idString) {
                continue;
            }

            pendingGiftIds.insert(pendingIndex, {
                id: idString,
                timestamp: timestamp
            });

            pendingIndex++;
        }
    }

    private function getPendingGiftIds():Array<String> {
        var ids:Array<String> = [];

        for (entry in pendingGiftIds) {
            ids.push(entry.id);
        }

        return ids;
    }

    public static function getIdsMissingFromSecondList(firstList:Array<Dynamic>, secondList:Array<Dynamic>):Array<Dynamic> {
        var result:Array<Dynamic> = [];

        var firstIndex = 0;
        var secondIndex = 0;

        while (firstIndex < firstList.length) {
            var firstId = Std.parseInt(Std.string(firstList[firstIndex]));

            if (secondList == null || secondIndex >= secondList.length) {
                result.push(firstList[firstIndex]);
                firstIndex++;
                continue;
            }

            var secondId = Std.parseInt(Std.string(secondList[secondIndex]));

            if (firstId == secondId) {
                firstIndex++;
                secondIndex++;
            }
            else if (firstId < secondId) {
                result.push(firstList[firstIndex]);
                firstIndex++;
            }
            else {
                secondIndex++;
            }
        }

        return result;
    }

    private function mergeArrays(first:Array<Dynamic>, second:Array<Dynamic>):Array<Dynamic> {
        var result:Array<Dynamic> = [];

        var i = 0;
        var j = 0;

        while (i < first.length && j < second.length) {
            var a = Std.parseInt(Std.string(first[i]));
            var b = Std.parseInt(Std.string(second[j]));

            if (a == b) {
                result.push(first[i]);
                i++;
                j++;
            }
            else if (a < b) {
                result.push(first[i]);
                i++;
            }
            else {
                result.push(second[j]);
                j++;
            }
        }

        while (i < first.length) {
            result.push(first[i]);
            i++;
        }

        while (j < second.length) {
            result.push(second[j]);
            j++;
        }

        return result;
    }
}
