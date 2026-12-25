//= require jquery-min.js
//= require bootstrap-min.js
//= require bootstrap.file-input.js
//= require mousetrap-min.js
//= require jquery-visible-min.js
//= require underscore-min.js
//= require backbone-min.js

_.templateSettings = {
  interpolate: /\{\{\=(.+?)\}\}/g,
  evaluate: /\{\{(.+?)\}\}/g
};

var Story = Backbone.Model.extend({
  defaults: function() {
    return {
      "open" : false,
      "selected" : false,
      "has_note":(this.get("notes")!=null && this.get("notes")!=""),
      "note_opacity":"0.3;",
    }
  },

  toggle: function() {
    if (this.get("open")) {
      this.close();
    } else {
      this.open();
    }
  },

  shouldSave: function() {
    return this.changedAttributes() && this.get("id") > 0;
  },

  open: function() {
    this.clearMetaData()
    if (!this.get("keep_unread")) this.set("is_read", true);
    if (this.shouldSave()) this.save();
    if(this.collection){
      this.collection.closeOthers(this);
      this.collection.unselectAll();
      this.collection.setSelection(this);
    }
    this.set("open", true);
    this.set("selected", true);
  },
  toggleKeepUnread: function() {
    if (this.get("keep_unread")) {
      this.set("keep_unread", false);
      this.set("is_read", true);
    } else {
      this.set("keep_unread", true);
      this.set("is_read", false);
    }
    if (this.shouldSave()) this.save();
  },

  toggleStarred: function() {
    if (this.get("is_starred")) {
      this.set("is_starred", false);
    } else {
      this.set("is_starred", true);
    }
    if (this.shouldSave()) this.save();
  },
  //updateNote: function(val){
    //this.set("notes",val);
  //},

  close: function() {
    this.clearMetaData()
    this.set("open", false);
  },

  select: function() {
    if(this.collection) this.collection.unselectAll();
    this.set("selected", true);
  },

  unselect: function() {
    this.set("selected", false);
  },
  openInTab: function() {
    window.open(this.get("permalink"), '_blank');
  },
  setNoteModalToreadOnly:function(e){
      $("#note-modal-existing").show()
      $("#note-modal-edit-content").hide()
      $("#note-modal-edit").show()
  },
  clearMetaData:function(e){
      this.setNoteModalToreadOnly()
      $("#newCategoryInput").val("")
      $(".categoryItems").remove()
      this.closeAllModals()
  },
  closeAllModals:function(e){
    // A page without the note pop-up must still be able to open stories.
    var noteEditor = $("#note-modal-edit-content")[0];
    if (!noteEditor || noteEditor.style.display=="none"){
      $(".modals").hide()
    }else{
      $(".freemodals").hide()
    }
  }
});

var StoryView = Backbone.View.extend({
  tagName: "li",
  className: "story",

  template: "#story-template",

  events: {
    "click .rowigloo" : "markread",
    "click .storyexpand" : "storyClicked",
    "click .add_note" : "addnote",
    "click .add_cat" : "loadCategoryView",
    "click .story-keep-unread" : "toggleKeepUnread",
    "click .story-starred" : "toggleStarred",
  },

  initialize: function() {
    this.template = _.template($(this.template).html());
    this.listenTo(this.model, 'add', this.render);
    this.listenTo(this.model, 'change:selected', this.itemSelected);
    this.listenTo(this.model, 'change:open', this.itemOpened);
    this.listenTo(this.model, 'change:is_read', this.itemRead);
    this.listenTo(this.model, 'change:keep_unread', this.itemKeepUnread);
    this.listenTo(this.model, 'change:is_starred', this.itemStarred);
  },

  render: function() {
    var jsonModel = this.model.toJSON();
    this.$el.html(this.template(jsonModel));
    if (jsonModel.notes!=null && jsonModel.notes!=''){
      this.$(".fa-paragraph").css("opacity", "1");
    }
    if (jsonModel.categories!=null && jsonModel.categories!=''){
      this.$(".fa-key").css("opacity", "1");
    }
    if (jsonModel.is_starred) {
      this.$(".story-starred > i").attr("class", "fas fa-star");
    }
    if (jsonModel.is_read) {
      this.$el.addClass('read');
    }
    if (jsonModel.keep_unread) {
      this.$el.addClass('keepUnread');
    }
    return this;
  },
  itemRead: function() {
    this.$el.toggleClass("read", this.model.get("is_read"));
  },
  itemOpened: function() {
    if (this.model.get("open")) {
      this.$el.addClass("open");
      $(".story-lead", this.$el).fadeOut(1000);
      window.scrollTo(0, this.$el.offset().top);
    } else {
      this.$el.removeClass("open");
      $(".story-lead", this.$el).show();
    }
  },
  itemSelected: function() {
    this.$el.toggleClass("cursor", this.model.get("selected"));
    if (!this.$el.visible()) window.scrollTo(0, this.$el.offset().top);
  },
  itemKeepUnread: function() {

    this.$el.toggleClass("keepUnread", this.model.get("keep_unread"));
    if (this.model.get("keep_unread")){
        this.$(".story-keep-unread > i").css("opacity", "1");
      }
      else{
        this.$(".story-keep-unread > i").css("opacity", "0.3");
      }
  },
  loadCategoryView: function(e){
    let thisid=this.model.get("id")
    this.model.setNoteModalToreadOnly()
    //this.model.closeAllModals()
    let modal = $("#category-modal")
    let closeBtn = document.querySelector("#categories-modal-close")
    let editBtn=document.querySelector("#categories-modal-edit") 
    let submitBtn=document.querySelector("#categories-modal-submit-content")
    let initCategories=this.model.get("categories")
    $("#categoriesUL").append(
      initCategories.map(cat => 
       $('<li class="categorieslistitem categoryItems">').text(cat).append('<span></span>')
      )
    );
    modal[0].style.top=(this.$el.offset().top+10).toString()+"px"
    modal.toggle()
    let thism=this
    submitBtn.onclick=function () {

      var newCat=$("#newCategoryInput").val()
      if (newCat==""){return }
      $("#categoriesUL").append(
        $('<li class="categorieslistitem categoryItems">').text(newCat).append('<span class="item_close">×</span>'))
      
      var newCategories=$( ".categoryItems" ).toArray().map(function(c){return c.firstChild.data})
        if ((newCategories.length!=initCategories.length) && (newCategories.length>0)){
          thism.model.set("categories",newCategories);
          thism.model.save();  
        }
        $("#newCategoryInput").val("")
      }

    closeBtn.onclick = function(){
      thism.model.clearMetaData()
    }
    //window.onclick = function(e){

      //if(e.target.className.includes("categorieslistitem")){
        //thism.model.clearMetaData()
        //thism.model.closeAllModals()
      //}
    //}
    //this.model.save();
  },  
  itemStarred: function() {
    var icon = this.model.get("is_starred") ? "fas fa-star" : "far fa-star";
    this.$(".story-starred > i").attr("class", icon);
  },
  storyClicked: function(e) {
     if (this.model.get("keep_unread")){
        this.$(".story-keep-unread > i").css("opacity", "1");
      }
    
    if (e.metaKey || e.ctrlKey || e.which == 2) {
      var backgroundTab = window.open(this.model.get("permalink"));
      if (backgroundTab) backgroundTab.blur();
      window.focus();
      if (!this.model.get("keep_unread")) this.model.set("is_read", true);
      if (this.model.shouldSave()) this.model.save();
    } else {
      this.model.toggle();
      window.scrollTo(0, this.$el.offset().top);
    }
  },
  markread: function(e){
      if (!this.model.get("keep_unread")) this.model.set("is_read", true);
      this.model.save();
  },
  resetModal:function(e){
      let thisid=this.model.get("id")
      $("#note-modal-existing-"+thisid).show()
      $("#note-modal-edit-content-"+thisid).hide()
      $("#note-modal-edit-"+thisid).show()
      $("#note-modal-"+thisid).hide()
  },
  addnote: function(e){
    let thisid=this.model.get("id")
    this.model.setNoteModalToreadOnly()
    let modal = document.querySelector("#note-modal")
    let closeBtn = document.querySelector("#note-modal-close")
    let editBtn=document.querySelector("#note-modal-edit") 
    let submitBtn=document.querySelector("#note-modal-submit-content")
    let deleteNoteBtn=document.querySelector("#note-modal-delete-content")
    let initnote=this.model.get("notes")
    $("#note-modal-existing").text(initnote)
    modal.style.opacity=1;
    modal.style.display = "block"
    editBtn.onclick = function(){
        $("#note-modal-new").val(initnote)
        $("#note-modal-existing").hide()
        $("#note-modal-edit-content").show()
        $("#note-modal-edit").hide()
    }
    let thism=this
    submitBtn.onclick=function () {
      thism.model.set("notes",$("#note-modal-new").val());
      thism.model.set("has_note",true)
      thism.model.save();  
      thism.model.setNoteModalToreadOnly()
      thism.$(".fa-paragraph").css("opacity", "1");
      $(".note-modal").hide()
    }
    deleteNoteBtn.onclick=function () {
      $("#note-modal-new").val(null)
      thism.model.set("has_note",false)

      thism.model.set("notes",$("#note-modal-new").val());
      thism.model.save();
      $("#note-modal-existing").show()
      $("#note-modal-edit-content").hide()
      $("#note-modal-edit").show()
      thism.$(".fa-paragraph").css("opacity", "0.3");
      $(".note-modal").hide()
    }
      
    closeBtn.onclick = function(){
      modal.style.display = "none"
      thism.model.setNoteModalToreadOnly()
      $(".note-modal").hide()
    }
    window.onclick = function(e){
      if(e.target == modal){
        thism.model.setNoteModalToreadOnly()
        $(".note-modal").hide()
      }
    }
    this.model.save();
  },  
  toggleKeepUnread: function() {
    this.model.toggleKeepUnread();
  },

  toggleStarred: function(e) {
    e.stopPropagation();
    this.model.toggleStarred();
  }
});

var StoryList = Backbone.Collection.extend({
  model: Story,
  url: "/stories",

  initialize: function() {
    this.cursorPosition = -1;
  },

  max_position: function() {
    return this.length - 1;
  },

  unreadCount: function() {
    return this.where({is_read: false}).length;
  },

  closeOthers: function(modelToSkip) {
    this.each(function(model) {
      if (model.id != modelToSkip.id) {
        model.close();
      }
    });
  },

  selected: function() {
    return this.where({selected: true});
  },

  unselectAll: function() {
    _.invoke(this.selected(), "unselect");
  },

  selectedStoryId: function() {
    var selectedStory = this.at(this.cursorPosition);
    return selectedStory ? selectedStory.id : -1;
  },

  setSelection: function(model) {
    this.cursorPosition = this.indexOf(model);
  },

  moveCursorDown: function() {
    if (this.cursorPosition < this.max_position()) {
      this.cursorPosition++;
    } else {
      this.cursorPosition = 0;
    }

    this.at(this.cursorPosition).select();
  },

  moveCursorUp: function() {
    if (this.cursorPosition > 0) {
      this.cursorPosition--;
    } else {
      this.cursorPosition = this.max_position();
    }

    this.at(this.cursorPosition).select();
  },

  openCurrentSelection: function() {
    this.at(this.cursorPosition).open();
  },

  toggleCurrent: function() {
    if (this.cursorPosition < 0) this.cursorPosition = 0;
    this.at(this.cursorPosition).toggle();
  },

  viewCurrentInTab: function() {
    if (this.cursorPosition < 0) this.cursorPosition = 0;
    this.at(this.cursorPosition).openInTab();
  },

  toggleCurrentKeepUnread: function() {
    if (this.cursorPosition < 0) this.cursorPosition = 0;
    this.at(this.cursorPosition).toggleKeepUnread();
  },

  toggleCurrentStarred: function() {
    if (this.cursorPosition < 0) this.cursorPosition = 0;
    this.at(this.cursorPosition).toggleStarred();
  }
});

var AppView = Backbone.View.extend({
  el: "#stories",

  initialize: function(collection) {
    this.stories = collection;
    this.el = $(this.el);
    this.listenTo(this.stories, 'add', this.addOne);
    this.listenTo(this.stories, 'reset', this.addAll);
    this.listenTo(this.stories, 'all', this.render);
  },

  loadData: function(data) {
    this.stories.reset(data);
  },

  render: function() {
    var unreadCount = this.stories.unreadCount();

    if (unreadCount === 0) {
      document.title = window.i18n.titleName;
    } else {
      document.title = "(" + unreadCount + ") " + window.i18n.titleName;
    }
  },

  addOne: function(story) {
    var view = new StoryView({model: story});
    this.$("#story-list").append(view.render().el);
  },

  addAll: function() {
    this.stories.each(this.addOne, this);
  },

  moveCursorDown: function() {
    this.stories.moveCursorDown();
  },

  moveCursorUp: function() {
    this.stories.moveCursorUp();
  },

  openCurrentSelection: function() {
    this.stories.openCurrentSelection();
  },

  toggleCurrent: function() {
    this.stories.toggleCurrent();
  },

  viewCurrentInTab: function() {
    this.stories.viewCurrentInTab();
  },

  toggleCurrentKeepUnread: function() {
    this.stories.toggleCurrentKeepUnread();
  },

  toggleCurrentStarred: function() {
    this.stories.toggleCurrentStarred();
  },
});

$(document).ready(function() {
  $("#sidenoteUL").on("dblclick","li",function() {
      var ogText=this.firstChild.textContent
      this.setAttribute("data-state","open")
      $(this).append($('<i class="fas fa-pen-nib note-edit-submit"></i>'))
      $(this).append($('<textarea id="editSidenoteInput" style="width:90%"></textarea>').val(ogText))
      $(".note-edit-submit").click(function(){
        if ($("#editSidenoteInput").val()!="" && ogText!=$("#editSidenoteInput").val()){
          $.post("/sidenotes/update", { sidenote: new_sidenote,id: this.id}, function(result){});
        };
  //'<input class="inplace-edit" type="text" name="search" placeholder='+this.val()+'/>'

      });
  });
  $("#sidenoteUL").on(".note-edit-submit",function(){

  });
  $(".addSidenoteBtn").click(function(e) {
      e.preventDefault();
      var $this = $(this);
      var new_sidenote=$("#newSidenoteInput").val()
      if (new_sidenote!=""){
        $.post("/sidenotes/add", { sidenote: new_sidenote}, function(result){
          appendSidenoteElementByVal(new_sidenote,result.sidenoteid)
        });
      }
      else{
        alert("You must write something!");
      }
    });

  $(".searchBarSpan").click(function(e) {
      e.preventDefault();
      $(this).addClass("active");
      $(".searchBar").show();
  });
  $(".submitSearch").click(function(e){
    //data-state="closed"
    e.preventDefault();
    var term=$("#searchbox").val()
    if (CurrentSearch==term || term==""){
      return
    }
    else{
      CurrentSearch=term
    }

    $.getJSON("/stories/search", { search: term}, function(result){
        SearchResults=result
        if (SearchResults.length>0){
          $("#searchlistUL").empty();
        }
        $.each(result, function(i, field){           
          var mainRowObj=$('<h4 class="searchRow searchListItem">').text(field.title)
          var subRowObj=$('<p class="searchRow searchListItem">').text(field.source + ", " +field.pretty_date)
          var listObj=$('<li class="searchListItem">')
          listObj.attr('id',i) 
            
          listObj.append(subRowObj).append(mainRowObj)
          $("#searchlistUL").append(listObj)
        });
    });

   });
  $("#searchlistUL").on('click', ".searchListItem",function(e){
    let nav=document.getElementById("searchBarNavExpand")
    $("#searchContainer").empty()
    //if (nav.getAttribute("data-state")=="opened"){
      //nav.style.width="0"
      //nav.setAttribute("data-state","closed")
      //$("#searchContainer")[0].innerHTML=""
    //}else{
      $("#searchBarNavExpand").attr("data-state","opened")
      var story=SearchResults[this.parentElement.id]
      if (this.parentElement.id=="searchlistUL"){
        story=SearchResults[this.id]
      }
      var storyBody=$('<div class="story-body">')
      var stryContainer=$('<div class="story-body-container row-fluid">')
      var title=$('<h2 class="story-body searchRow">').text(story.title)
      var details = $('<p class="story-body searchRow">').text(story.source + ", " +story.pretty_date)
      var body=$('<h4 class="story-body searchRow">').text(story.body)
      storyBody.append(details).append(title).append(body)
      stryContainer.append(storyBody)
      $(".searchResultExpand").append(stryContainer);
      nav.style.width = "70%";
      nav.style.position="fixed";
      nav.style.left="30%"
      nav.setAttribute("data-state","opened")
  });

  $("#searchbox").keypress(function(event) { 
      if (event.keyCode === 13) { 
        $(".submitSearch").click(); 
      } 
  }); 
  $("#newCategoryInput").keypress(function(event) { 
      if (event.keyCode === 13) { 
        $("#categories-modal-submit-content").click(); 
      } 
  }); 
  $("#newSidenoteInput").keypress(function(event) { 
      if (event.keyCode === 13) { 
        $("#categories-modal-submit-content").click(); 
      } 
  }); 
  
  $(document).click(function(e) {
    if (!$(e.target).closest(".search").length) { //another way to do this is to stop event propagation
      $(".search.active").removeClass('active');
    }
  });
  $(".sidenotelist").ready(function(e){
    var sidenotes=$.getJSON("/sidenotes", function(result){
      $.each(result, function(i, field){
        appendSidenoteElementByVal(field.entry,field.id)
      });
    });
  });
  $(".remove-feed").click(function(e) {
    e.preventDefault();
    var $feed = $(this).parents("li");
    var feedId = $feed.data("id");

    if (!(feedId > 0)) { return; }
    if (!window.confirm("Delete this feed and all of its stories?")) { return; }

    $.ajax({url: "/feeds/" + feedId, type: "DELETE"})
      .done(function() {
        $feed.fadeOut(500, function() { $(this).remove(); });
      })
      .fail(function() { alert("The feed could not be deleted."); });
  });

  Mousetrap.bind("?", function() {
    $("#shortcuts").modal('toggle');
  });

});
