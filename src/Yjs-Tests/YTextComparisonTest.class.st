"
I test what a YTextComparison tells about two revisions. `first` belongs to 'user a' and `second` to 'user b'. Both keep what is deleted.
"
Class {
	#name : 'YTextComparisonTest',
	#superclass : 'TestCase',
	#instVars : [
		'first',
		'second',
		'people',
		'before'
	],
	#category : 'Yjs-Tests-Whole library',
	#package : 'Yjs-Tests',
	#tag : 'Whole library'
}

{ #category : 'asserting' }
YTextComparisonTest >> assert: aComparison reports: aCollection [

	self assert: aComparison report lines equals: aCollection
]

{ #category : 'asserting' }
YTextComparisonTest >> assertCannotCompareFrom: aSnapshot to: anotherSnapshot [

	self
		should: [
				YTextComparison
					of: (self textIn: first)
					from: aSnapshot
					to: anotherSnapshot
					people: people ]
		raise: YError
		whoseDescriptionIncludes: 'does not have all'
		description: 'What the newer one lacks is not removed'
]

{ #category : 'asserting' }
YTextComparisonTest >> assertPositionsIn: aComparison [
	"What a span says about its place is there in the text."

	aComparison spans select: [ :each | each isText ] thenDo: [ :each |
			each isAdded ifFalse: [
				self
					assert: (aComparison textBefore copyFrom: each positionBefore to: each positionBefore + each size - 1)
					equals: each content ].
			each isRemoved ifFalse: [
				self assert: (aComparison textAfter copyFrom: each positionAfter to: each positionAfter + each size - 1) equals: each content ] ]
]

{ #category : 'asserting' }
YTextComparisonTest >> assertRebuilds: aComparison [
	"The spans alone hold both texts. The document tells them in another way."

	| old |
	old := self textIn: (before documentFrom: first).
	self assert: aComparison textBefore equals: old string.
	self assert: aComparison textAfter equals: (self textIn: first) string.
	self assertPositionsIn: aComparison
]

{ #category : 'asserting' }
YTextComparisonTest >> assertStepsGrowWithTextAfter: aBlock [
	"In a text that is four times as long, a comparison that goes through it once takes about four times as many steps. One that goes back to its beginning for each change takes many more."

	| few many |
	few := self stepsToCompare: 20 after: aBlock.
	many := self stepsToCompare: 80 after: aBlock.
	self assert: many < (5 * few) description: [
			'{1} steps became {2}' format: {
					few.
					many } ]
]

{ #category : 'running' }
YTextComparisonTest >> beginWith: aString [
	"The first user writes aString, both have it, and the comparison begins there."

	(self textIn: first) add: aString.
	self exchange.
	self remember
]

{ #category : 'running' }
YTextComparisonTest >> beginWithManyColors: anInteger [
	"The first user writes a red text and gives anInteger letters in it a color of their own."

	(self textIn: first) add: (String new: 2 * anInteger withAll: $x).
	self
		format: 'color'
		to: 'red'
		from: 1
		to: 2 * anInteger
		in: first.
	self colorLetters: anInteger in: first.
	self exchange.
	self remember
]

{ #category : 'running' }
YTextComparisonTest >> colorLetters: anInteger in: aDocument [
	"Every second letter gets a color that no other one has."

	1 to: anInteger do: [ :index |
			self
				format: 'color'
				to: (1000 * aDocument clientId + index) printString
				from: 2 * index
				to: 2 * index
				in: aDocument ]
]

{ #category : 'accessing' }
YTextComparisonTest >> comparison [
	"Compare what the first user has now with the time of remember."

	^ YTextComparison of: (self textIn: first) since: before people: people
]

{ #category : 'running' }
YTextComparisonTest >> exchange [

	second applyUpdate: (first asUpdateSince: second stateVectorBytes) origin: 'network'.
	first applyUpdate: (second asUpdateSince: first stateVectorBytes) origin: 'network'
]

{ #category : 'running' }
YTextComparisonTest >> format: aString to: anObject from: start to: end in: aDocument [

	(self textIn: aDocument) format: { (aString -> anObject) } asDictionary from: start to: end
]

{ #category : 'running' }
YTextComparisonTest >> newDocument: anInteger [

	^ YDocument new
		  clientId: anInteger;
		  isCollecting: false;
		  yourself
]

{ #category : 'running' }
YTextComparisonTest >> remember [

	before := YSnapshot of: first
]

{ #category : 'running' }
YTextComparisonTest >> setUp [

	super setUp.
	first := self newDocument: 1.
	second := self newDocument: 2.
	people := YPermanentUserData on: first.
	people mapTo: 'user a'.
	(YPermanentUserData on: second) mapTo: 'user b'
]

{ #category : 'running' }
YTextComparisonTest >> stepsToCompare: anInteger after: aBlock [
	"Answer how many steps the virtual machine takes to compare a text with anInteger colors, when aBlock changed it for the second user. A clock would answer something else each time."

	| steps |
	self setUp.
	self beginWithManyColors: anInteger.
	aBlock value: anInteger.
	self exchange.
	steps := 0.
	thisContext runSimulated: [ self comparison ] contextAtEachStep: [ :context | steps := steps + 1 ].
	^ steps
]

{ #category : 'tests' }
YTextComparisonTest >> testAuthorsOfInsertionAndDeletionAreDistinct [
	"The second user removes what the first one wrote, and the first one only receives it."

	| span |
	self beginWith: 'abc'.
	(self textIn: second) removeAt: 2.
	self exchange.
	span := self comparison changes first.
	self assert: span isRemoved.
	self assert: span insertion label equals: 'user a'.
	self assert: span insertion client equals: 1.
	self assert: span deletion label equals: 'user b'.
	self assert: span deletion client equals: nil.
	self assert: span deletion status equals: #known
]

{ #category : 'tests' }
YTextComparisonTest >> testCollected [
	"The label is still there, and the text is not. Nobody can say where the text behind it stood."

	| comparison spans |
	first isCollecting: true.
	self beginWith: 'Hello world'.
	(self textIn: second) removeFrom: 3 to: 8.
	self exchange.
	comparison := self comparison.
	self deny: comparison isComplete.
	self assert: comparison reports: #( 'removed at 3 by user b, written by user a: 6 collected elements'
		   'Older revision: The document has thrown away 6 elements that were removed: see YDocument>>isCollecting:.' ).
	spans := comparison spans.
	self assert: (spans collect: [ :each | each content ]) equals: #( 'He' nil 'rld' ).
	self assert: (spans collect: [ :each | each positionBefore ]) equals: #( 1 3 nil ).
	self assert: (spans collect: [ :each | each positionAfter ]) equals: #( 1 3 3 ).
	self assert: spans last attributesBefore equals: nil.
	self should: [ comparison textBefore ] raise: YError.
	self assert: comparison textAfter equals: 'Herld'
]

{ #category : 'tests' }
YTextComparisonTest >> testCollectedMarks [
	"The third word became bold because the first user made the range longer. The mark that says so was collected."

	| attribution |
	self beginWith: 'one two three'.
	first isCollecting: true.
	self
		format: 'bold'
		to: true
		from: 5
		to: 7
		in: second.
	self exchange.
	self
		format: 'bold'
		to: true
		from: 1
		to: 7
		in: first.
	attribution := self comparison changes last formatting at: 'bold'.
	self assert: attribution status equals: #ambiguous.
	self assert: attribution name equals: 'user a or somebody unknown'
]

{ #category : 'tests' }
YTextComparisonTest >> testCollectedType [
	"Of a type that was removed nothing is left at all."

	| inner comparison |
	first isCollecting: true.
	inner := (first getMap: 'map') at: 'inner' put: (YText from: 'one two').
	self remember.
	(first getMap: 'map') removeKey: 'inner'.
	comparison := YTextComparison of: inner since: before people: people.
	self assert: comparison limits first equals: 'Older revision: The text itself was removed and collected.'.
	self should: [ comparison textBefore ] raise: YError
]

{ #category : 'tests' }
YTextComparisonTest >> testComparingChangesNothing [
	"Items are cut while I look. Nobody hears of it, and the bytes stay the same."

	| updates bytes |
	self beginWith: 'Hello world'.
	(self textIn: first) removeFrom: 3 to: 8.
	updates := 0.
	first whenUpdatedDo: [ updates := updates + 1 ] for: self.
	bytes := first asUpdate.
	self comparison.
	self assert: updates equals: 0.
	self assert: first asUpdate equals: bytes
]

{ #category : 'tests' }
YTextComparisonTest >> testDeltaWithLabels [
	"The same as `toDelta` of Yjs with a callback that asks PermanentUserData."

	self beginWith: 'abc'.
	(self textIn: second)
		removeAt: 1;
		add: 'd'.
	self exchange.
	self
		assert:
		(YJsonWriter stringFrom: ((self textIn: first) asDeltaIn: (YSnapshot of: first) since: before people: people) asJsonValue)
		equals:
		'[{"insert":"a","attributes":{"ychange":{"user":"user b","type":"removed"}}},{"insert":"bc"},{"insert":"d","attributes":{"ychange":{"user":"user b","type":"added"}}}]'
]

{ #category : 'tests' }
YTextComparisonTest >> testDisconnectedPeerReceivesADeletion [
	"The first user wrote more in between, and is not the one who removed."

	self beginWith: 'one two three'.
	(self textIn: second) removeFrom: 5 to: 8.
	(self textIn: first) add: ' four'.
	self exchange.
	self
		assert: self comparison
		reports: #( 'removed at 5 by user b, written by user a: ''two ''' 'added at 10 by user a: '' four''' ).
	self assertRebuilds: self comparison
]

{ #category : 'tests' }
YTextComparisonTest >> testEmoji [
	"An emoji is one character in Pharo and two elements in the document. What stands behind it keeps its place and its label."

	| emoji comparison |
	emoji := (Character codePoint: 16r1F600) asString.
	self beginWith: emoji , 'ab' , emoji , 'cd'.
	(self textIn: second) removeFrom: 3 to: 4.
	(self textIn: first) removeAt: 5.
	self exchange.
	comparison := self comparison.
	self assert: comparison reports: {
			('removed at 3 by user b, written by user a: ' , ('b' , emoji) printString).
			'removed at 5 by user a, written by user a: ''c''' }.
	self assert: comparison changes first length equals: 3.
	self assert: comparison changes first size equals: 2.
	self assertRebuilds: comparison
]

{ #category : 'tests' }
YTextComparisonTest >> testFormatting [
	"Who formats changes no text. The mark in the text tells who it was, and whoever takes it away is recorded."

	| comparison |
	self beginWith: 'plain text'.
	(self textIn: second) format: { ('bold' -> true) } asDictionary from: 1 to: 5.
	self exchange.
	comparison := self comparison.
	self assert: comparison reports: #( 'formatted at 1, written by user a: ''plain'', bold from nil to true by user b' ).
	self assertEmpty: comparison changes first attributesBefore.
	self assert: (comparison changes first attributesAfter at: 'bold').
	self assert: (comparison changesOf: 'user b') size equals: 1.
	self remember.
	(self textIn: first) format: { ('bold' -> nil) } asDictionary from: 1 to: 2.
	self assert: self comparison reports: #( 'formatted at 1, written by user a: ''pl'', bold from true to nil by user a' )
]

{ #category : 'tests' }
YTextComparisonTest >> testFormattingAfterSeveralValues [
	"Everybody is online. The first user clears the color, and the second user never does. The marks do not tell that any more, so nobody may be named alone for it."

	| cleared |
	self beginWith: 'abcde'.
	self
		format: 'color'
		to: 'blue'
		from: 2
		to: 4
		in: second.
	self
		format: 'color'
		to: 'red'
		from: 1
		to: 3
		in: second.
	self exchange.
	self remember.
	self
		format: 'color'
		to: 'blue'
		from: 1
		to: 1
		in: second.
	self
		format: 'color'
		to: 'blue'
		from: 1
		to: 5
		in: second.
	self exchange.
	self
		format: 'color'
		to: nil
		from: 1
		to: 5
		in: first.
	self exchange.
	self
		format: 'color'
		to: 'blue'
		from: 3
		to: 5
		in: second.
	self exchange.
	cleared := self comparison changes reject: [ :each | each attributesAfter includesKey: 'color' ].
	self assert: (cleared collect: [ :each | each content ]) equals: #( 'a' 'b' ).
	cleared do: [ :each | self assert: (each formatting at: 'color') status equals: #ambiguous ]
]

{ #category : 'tests' }
YTextComparisonTest >> testFormattingInHistory [
	"The same from the updates that a history kept."

	| history comparison |
	self beginWith: 'one two three'.
	history := YHistory of: first.
	self
		format: 'bold'
		to: true
		from: 1
		to: 13
		in: first.
	self exchange.
	self
		format: 'bold'
		to: nil
		from: 5
		to: 7
		in: second.
	self exchange.
	comparison := history
		              compareFrom: 0
		              to: history size
		              people: people
		              text: [ :document | self textIn: document ].
	self assertEmpty: (comparison changesOf: 'user b').
	self assert: ((comparison changesOf: 'user a') last formatting at: 'bold') status equals: #known
]

{ #category : 'tests' }
YTextComparisonTest >> testFormattingInsideFormatting [
	"Behind the range of the second user stands a mark of the second user that sets the value of the first one again."

	| comparison |
	self beginWith: 'one two three'.
	self
		format: 'bold'
		to: true
		from: 1
		to: 13
		in: first.
	self exchange.
	self
		format: 'bold'
		to: nil
		from: 5
		to: 7
		in: second.
	self exchange.
	comparison := self comparison.
	self assert: comparison reports: #( 'formatted at 1, written by user a: ''one '', bold from nil to true by user a'
		   'formatted at 8, written by user a: '' three'', bold from nil to true by user a' ).
	self assert: (comparison changesOf: 'user a') size equals: 2.
	self assertEmpty: (comparison changesOf: 'user b')
]

{ #category : 'tests' }
YTextComparisonTest >> testFormattingInsideTooManyRanges [
	"Behind the middle of the text, more ranges are open than are kept. There somebody unknown is named too."

	| depth changes |
	depth := YFormattingState maximumPassed + 20.
	(self textIn: first) add: (String new: 2 * depth withAll: $x).
	self exchange.
	self remember.
	1 to: depth do: [ :index |
			self
				format: 'color'
				to: index printString
				from: index
				to: 2 * depth - index
				in: second ].
	self exchange.
	changes := self comparison changes.
	self assert: (changes first formatting at: 'color') label equals: 'user b'.
	changes do: [ :each | self assertCollection: (each formatting at: 'color') labels hasSameElements: #( 'user b' ) ].
	self assert: (changes anySatisfy: [ :each | (each formatting at: 'color') status = #ambiguous ])
]

{ #category : 'tests' }
YTextComparisonTest >> testFormattingOfManyColorsAtOnce [
	"A color holds everywhere in both revisions. The first letter is red and stays so."

	self beginWithManyColors: 150.
	self
		format: 'color'
		to: 'red'
		from: 1
		to: 300
		in: second.
	self exchange.
	self assert: self comparison changes size equals: 150.
	self comparison changes do: [ :each | self assert: (each formatting at: 'color') label equals: 'user b' ]
]

{ #category : 'tests' }
YTextComparisonTest >> testFormattingOfManyColorsTakenAway [
	"The second user takes away all colors, and no mark is left that says so."

	self beginWithManyColors: 150.
	self
		format: 'color'
		to: nil
		from: 1
		to: 300
		in: second.
	self exchange.
	self assert: self comparison changes size equals: 300.
	self comparison changes do: [ :each | self assert: (each formatting at: 'color') label equals: 'user b' ]
]

{ #category : 'tests' }
YTextComparisonTest >> testFormattingOfManyColorsTakenAwayOneByOne [
	"Each letter had a color of its own. The second user makes them plain one by one, and only marks that are gone say it."

	(self textIn: first) add: (String new: 60 withAll: $x).
	1 to: 60 do: [ :index |
			self
				format: 'color'
				to: index printString
				from: index
				to: index
				in: first ].
	self exchange.
	self remember.
	1 to: 60 do: [ :index |
			self
				format: 'color'
				to: nil
				from: index
				to: index
				in: second ].
	self exchange.
	self assert: self comparison changes size equals: 60.
	self comparison changes do: [ :each | self assert: (each formatting at: 'color') label equals: 'user b' ]
]

{ #category : 'tests' }
YTextComparisonTest >> testFormattingTakenAway [
	"No new mark says that the first word is not bold any more."

	(self textIn: first) add: 'one two three'.
	self
		format: 'bold'
		to: true
		from: 1
		to: 13
		in: first.
	self exchange.
	self remember.
	self
		format: 'bold'
		to: nil
		from: 1
		to: 3
		in: second.
	self exchange.
	self assert: self comparison reports: #( 'formatted at 1, written by user a: ''one'', bold from true to nil by user b' )
]

{ #category : 'tests' }
YTextComparisonTest >> testFormattingTakenAwayByBoth [
	"Each user makes one word plain again. The marks of one word say nothing about the other one."

	(self textIn: first) add: 'one two three'.
	self
		format: 'bold'
		to: true
		from: 1
		to: 3
		in: first.
	self
		format: 'bold'
		to: true
		from: 5
		to: 7
		in: first.
	self exchange.
	self remember.
	self
		format: 'bold'
		to: nil
		from: 1
		to: 3
		in: first.
	self
		format: 'bold'
		to: nil
		from: 5
		to: 7
		in: second.
	self exchange.
	self assert: self comparison reports: #( 'formatted at 1, written by user a: ''one'', bold from true to nil by user a'
		   'formatted at 5, written by user a: ''two'', bold from true to nil by user b' )
]

{ #category : 'tests' }
YTextComparisonTest >> testFormattingThatCrossesOffline [
	"The end of the first user's range also ends the one of the second user, who only ever wanted bold text. Nobody chose that the last word is not bold any more."

	| comparison |
	(self textIn: first) add: 'one two three four'.
	self
		format: 'bold'
		to: true
		from: 1
		to: 4
		in: first.
	self
		format: 'bold'
		to: true
		from: 15
		to: 18
		in: first.
	self exchange.
	self remember.
	self
		format: 'bold'
		to: true
		from: 5
		to: 18
		in: second.
	self
		format: 'bold'
		to: nil
		from: 1
		to: 8
		in: first.
	self exchange.
	comparison := self comparison.
	self assert: comparison reports: #( 'formatted at 1, written by user a: ''one '', bold from true to nil by user a'
		   'formatted at 15, written by user a: ''four'', bold from true to nil by user b or somebody unknown' ).
	self assertEmpty: (comparison changesOf: 'user b')
]

{ #category : 'tests' }
YTextComparisonTest >> testFormattingThatTouchesOffline [
	"The first user wants the last word blue, and the end of the second user's range hides that."

	| comparison |
	(self textIn: first) add: 'one two three'.
	self
		format: 'color'
		to: 'red'
		from: 9
		to: 13
		in: first.
	self exchange.
	self remember.
	self
		format: 'color'
		to: 'red'
		from: 5
		to: 7
		in: second.
	self
		format: 'color'
		to: 'blue'
		from: 8
		to: 13
		in: first.
	self exchange.
	comparison := self comparison.
	self assert: comparison reports: #( 'formatted at 5, written by user a: ''two'', color from nil to ''red'' by user b'
		   'formatted at 9, written by user a: ''three'', color from ''red'' to nil by user a or somebody unknown' ).
	self assertEmpty: (comparison changesOf: 'user a')
]

{ #category : 'tests' }
YTextComparisonTest >> testFormattingWithAnotherValueInside [

	self beginWith: 'one two three'.
	self
		format: 'color'
		to: 'red'
		from: 1
		to: 13
		in: first.
	self exchange.
	self
		format: 'color'
		to: 'blue'
		from: 5
		to: 7
		in: second.
	self exchange.
	self assert: self comparison reports: #( 'formatted at 1, written by user a: ''one '', color from nil to ''red'' by user a'
		   'formatted at 5, written by user a: ''two'', color from nil to ''blue'' by user b'
		   'formatted at 8, written by user a: '' three'', color from nil to ''red'' by user a' )
]

{ #category : 'tests' }
YTextComparisonTest >> testHalfOfAnEmoji [
	"Somebody recorded the deletion of one unit only. The whole character belongs to the first part."

	| emoji clock comparison |
	emoji := (Character codePoint: 16r1F600) asString.
	self beginWith: 'a' , emoji , 'b'.
	clock := self comparison spans first id clock.
	(((first getMap: 'users') at: 'user c' put: YUserRecord newMap) at: 'ds') add: (YDeleteSet new
			 addClient: 1 clock: clock length: 2;
			 yourself) asBytes.
	people stop.
	people := YPermanentUserData on: first.
	(self textIn: first) removeFrom: 1 to: 3.
	comparison := self comparison.
	self assert: (comparison changes collect: [ :each | each content -> each deletion labels ]) equals: {
			('a' , emoji -> #( 'user c' )).
			('b' -> #(  )) }
]

{ #category : 'tests' }
YTextComparisonTest >> testHistory [
	"The history of this copy knows the time and the origin, for a document that collects too."

	| history comparison removal |
	first isCollecting: true.
	self beginWith: 'Hello world'.
	history := YHistory of: first.
	(self textIn: first) add: '!'.
	(self textIn: second) removeFrom: 1 to: 6.
	self exchange.
	comparison := history
		              compareFrom: 0
		              to: history size
		              people: people
		              text: [ :document | self textIn: document ].
	self assert: comparison reports: #( 'removed at 1 by user b, written by user a: ''Hello '''
	   'added at 6 by user a: ''!''' ).
	self assert: comparison textBefore equals: 'Hello world'.
	removal := (history entriesThatRemoved: comparison changes first) first.
	self assert: removal origin equals: 'network'.
	self assert: (history entriesThatAdded: comparison changes last) first origin equals: nil.
	self assertEmpty: (history entriesThatAdded: comparison changes first)
]

{ #category : 'tests' }
YTextComparisonTest >> testHistoryBetweenTwoChanges [

	| history comparison |
	history := YHistory of: first.
	(self textIn: first)
		add: 'a';
		add: 'b';
		add: 'c'.
	comparison := history
		              compareFrom: 1
		              to: 2
		              people: nil
		              text: [ :document | self textIn: document ].
	self assert: comparison textBefore equals: 'a'.
	self assert: comparison textAfter equals: 'ab'.
	self
		should: [
				history
					compareFrom: 3
					to: 2
					people: nil
					text: [ :document | self textIn: document ] ]
		raise: SubscriptOutOfBounds
]

{ #category : 'tests' }
YTextComparisonTest >> testInsertionInsideFormatting [
	"Text without formatting has marks around it too."

	self beginWith: 'one two three'.
	self
		format: 'bold'
		to: true
		from: 1
		to: 13
		in: first.
	self exchange.
	(self textIn: second) insert: 'X' at: 5 attributes: Dictionary new.
	self exchange.
	self assert: self comparison reports: #( 'formatted at 1, written by user a: ''one '', bold from nil to true by user a'
		   'added at 5 by user b: ''X''' 'formatted at 6, written by user a: ''two three'', bold from nil to true by user a' )
]

{ #category : 'tests' }
YTextComparisonTest >> testLongerFormatting [
	"The second user makes a range longer. All that says so is that the end of the first range was removed."

	self beginWith: 'one two three'.
	self
		format: 'bold'
		to: true
		from: 1
		to: 3
		in: first.
	self exchange.
	self
		format: 'bold'
		to: true
		from: 1
		to: 7
		in: second.
	self exchange.
	self assert: self comparison reports: #( 'formatted at 1, written by user a: ''one'', bold from nil to true by user a'
		   'formatted at 4, written by user a: '' two'', bold from nil to true by user b' )
]

{ #category : 'tests' }
YTextComparisonTest >> testMixedFormatting [

	| comparison |
	self beginWith: ''.
	(self textIn: first)
		insert: 'one' at: 1 attributes: { ('bold' -> true) } asDictionary;
		insert: 'two' at: 4 attributes: { ('color' -> 'red') } asDictionary;
		insert: 'three' at: 7 attributes: Dictionary new.
	self exchange.
	self remember.
	(self textIn: second)
		format: { ('color' -> 'blue') } asDictionary from: 2 to: 8;
		removeFrom: 5 to: 6.
	self exchange.
	comparison := self comparison.
	self assertRebuilds: comparison.
	self assert: comparison deltaAfter asJsonValue equals: (self textIn: first) asDelta asJsonValue.
	self assert: comparison deltaBefore asJsonValue equals: (self textIn: (before documentFrom: first)) asDelta asJsonValue.
	self assert: (comparison changes detect: [ :each | each isRemoved ]) content equals: 'wo'.
	self assert: ((comparison changes detect: [ :each | each isRemoved ]) attributesBefore at: 'color') equals: 'red'
]

{ #category : 'tests' }
YTextComparisonTest >> testNestedType [
	"The inner text has a comparison of its own, also after the one that held it was removed."

	| inner comparison |
	inner := (first getMap: 'map') at: 'inner' put: (YText from: 'one two').
	self exchange.
	self remember.
	((second getMap: 'map') at: 'inner') removeFrom: 1 to: 4.
	self exchange.
	comparison := YTextComparison of: inner since: before people: people.
	self assert: comparison reports: #( 'removed at 1 by user b, written by user a: ''one ''' ).
	self assert: comparison textBefore equals: 'one two'.
	(second getMap: 'map') removeKey: 'inner'.
	self exchange.
	comparison := YTextComparison of: inner since: before people: people.
	self assert: comparison textBefore equals: 'one two'.
	self assert: comparison textAfter equals: ''.
	self assert: comparison changes last deletion label equals: 'user b'
]

{ #category : 'tests' }
YTextComparisonTest >> testNotReceivedYet [

	| comparison |
	self beginWith: 'abc'.
	(self textIn: second) add: 'def'.
	comparison := YTextComparison
		              of: (self textIn: first)
		              from: before
		              to: (YSnapshot of: second)
		              people: people.
	self assert: comparison limits equals: #( 'Newer revision: The document has not received all that the revision holds.' ).
	self assert: comparison textBefore equals: 'abc'.
	self should: [ comparison textAfter ] raise: YError
]

{ #category : 'tests' }
YTextComparisonTest >> testObjects [
	"An object and a shared type count as one character each. The text leaves them out, the delta does not."

	| comparison image |
	self beginWith: 'ab'.
	image := { ('image' -> 'cat.png') } asDictionary.
	(self textIn: first) insert: image at: 2.
	self exchange.
	(self textIn: second) insert: (YText from: 'inner') at: 3.
	self exchange.
	comparison := self comparison.
	self assert: (comparison changes collect: [ :each | each positionAfter ]) equals: #( 2 3 ).
	self assert: (comparison changes first content at: 'image') equals: 'cat.png'.
	self assert: comparison changes second content string equals: 'inner'.
	self assert: comparison spans last positionBefore equals: 2.
	self assert: comparison spans last positionAfter equals: 4.
	self assert: comparison textAfter equals: 'ab'.
	self assert: comparison deltaAfter operations size equals: 4
]

{ #category : 'tests' }
YTextComparisonTest >> testOfflineEdits [

	self beginWith: 'Hello world'.
	(self textIn: first) removeFrom: 1 to: 6.
	(self textIn: second) insert: ' big' at: 6.
	self exchange.
	self
		assert: self comparison
		reports:
		#( 'removed at 1 by user a, written by user a: ''Hello''' 'added at 1 by user b: '' big''' 'removed at 6 by user a, written by user a: '' ''' ).
	self assertRebuilds: self comparison
]

{ #category : 'tests' }
YTextComparisonTest >> testOneLabelOnTwoClients [
	"The user comes back with a new client. Both belong to the label."

	| third |
	self beginWith: 'abc'.
	third := (self newDocument: 3)
		         applyUpdate: first asUpdate;
		         yourself.
	(YPermanentUserData on: third) mapTo: 'user a'.
	(self textIn: third)
		add: 'def';
		removeAt: 1.
	(self textIn: first) insert: '!' at: 1.
	first applyUpdate: third asUpdate.
	self assert: self comparison reports: #( 'added at 1 by user a: ''!''' 'removed at 1 by user a, written by user a: ''a'''
		   'added at 4 by user a: ''def''' ).
	self assert: (self comparison changesOf: 'user a') size equals: 3.
	self assertEmpty: (self comparison changesOf: 'user b').
	self assert: self comparison changes last insertion client equals: 3
]

{ #category : 'tests' }
YTextComparisonTest >> testReload [
	"A new copy that has only the saved bytes tells the same."

	| report late |
	self beginWith: 'Hello world'.
	(self textIn: second)
		removeFrom: 1 to: 6;
		add: '!'.
	self exchange.
	report := self comparison report.
	late := (self newDocument: 9)
		        applyUpdateV2: first asUpdateV2;
		        yourself.
	self
		assert:
			(YTextComparison of: (self textIn: late) since: (YSnapshot fromBytes: before asBytes) people: (YPermanentUserData on: late))
				report
		equals: report
]

{ #category : 'tests' }
YTextComparisonTest >> testRepeatedWords [
	"Only the elements tell which of the same words it was."

	self beginWith: 'to be to be to be'.
	(self textIn: second) removeFrom: 7 to: 12.
	(self textIn: first) insert: 'to be ' at: 1.
	self exchange.
	self
		assert: self comparison
		reports: #( 'added at 1 by user a: ''to be ''' 'removed at 7 by user b, written by user a: ''to be ''' ).
	self assertRebuilds: self comparison
]

{ #category : 'tests' }
YTextComparisonTest >> testRevisionsOfTwoOfflineCopies [
	"Neither of the two states came after the other, and in no order can they be compared."

	| after |
	self beginWith: 'one two'.
	(self textIn: first) add: ' three'.
	(self textIn: second) removeFrom: 1 to: 4.
	self remember.
	after := YSnapshot of: second.
	self exchange.
	self assertCannotCompareFrom: before to: after.
	self assertCannotCompareFrom: after to: before.
	self assertCannotCompareFrom: (YSnapshot of: first) to: before
]

{ #category : 'tests' }
YTextComparisonTest >> testSameFormattingOffline [
	"Both did it, so nobody is the one who did it."

	| comparison attribution |
	self beginWith: 'one two three'.
	self
		format: 'bold'
		to: true
		from: 5
		to: 7
		in: first.
	self
		format: 'bold'
		to: true
		from: 5
		to: 7
		in: second.
	self exchange.
	comparison := self comparison.
	self assert: comparison reports: #( 'formatted at 5, written by user a: ''two'', bold from nil to true by user a or user b' ).
	attribution := comparison changes first formatting at: 'bold'.
	self assert: attribution status equals: #ambiguous.
	self assert: attribution labels equals: #( 'user a' 'user b' ).
	self assert: attribution label equals: nil.
	self assert: (attribution candidates collect: [ :each | each client ]) equals: #( 1 2 ).
	self assertEmpty: (comparison changesOf: 'user a')
]

{ #category : 'tests' }
YTextComparisonTest >> testSameFormattingUnderOneLabel [
	"It was the label in any case, but nobody knows which of its clients."

	| author |
	self beginWith: 'plain text'.
	second := self newDocument: 5.
	second applyUpdate: first asUpdate.
	(YPermanentUserData on: second) mapTo: 'user a'.
	{
		first.
		second } do: [ :each |
			self
				format: 'bold'
				to: true
				from: 1
				to: 5
				in: each ].
	self exchange.
	author := self comparison changes first formatting at: 'bold'.
	self assert: author status equals: #known.
	self assert: author label equals: 'user a'.
	self assert: author client equals: nil.
	self assertCollection: (author candidates collect: [ :each | each client ]) hasSameElements: #( 1 5 )
]

{ #category : 'tests' }
YTextComparisonTest >> testSeveralAttributesInsideFormatting [
	"Who sets two attributes writes the marks of both in one go."

	| comparison last |
	self beginWith: 'one two three'.
	(self textIn: first)
		format: {
				('bold' -> true).
				('color' -> 'red') } asDictionary
		from: 1
		to: 13.
	self exchange.
	(self textIn: second)
		format: {
				('bold' -> nil).
				('color' -> 'blue') } asDictionary
		from: 5
		to: 7.
	self exchange.
	comparison := self comparison.
	last := comparison changes last.
	self assert: last content equals: ' three'.
	self assert: (last formatting values collect: [ :each | each label ]) equals: #( 'user a' 'user a' ).
	self assert: (comparison changesOf: 'user b') size equals: 1.
	self assert: (comparison changesOf: 'user b') first content equals: 'two'
]

{ #category : 'tests' }
YTextComparisonTest >> testStepsGrowWithText [

	self assertStepsGrowWithTextAfter: [ :count |
			self
				format: 'color'
				to: 'red'
				from: 1
				to: 2 * count
				in: second ].
	self assertStepsGrowWithTextAfter: [ :count |
			self
				format: 'color'
				to: nil
				from: 1
				to: 2 * count
				in: second ].
	self assertStepsGrowWithTextAfter: [ :count | self colorLetters: count in: second ]
]

{ #category : 'tests' }
YTextComparisonTest >> testTwoLabelsRemovedOneRange [
	"Only the middle was removed by both."

	| comparison |
	self beginWith: 'abcdef'.
	(self textIn: first) removeFrom: 1 to: 4.
	(self textIn: second) removeFrom: 3 to: 5.
	self exchange.
	comparison := self comparison.
	self assert: (comparison changes collect: [ :each | each content -> each deletion status ]) equals: {
			('ab' -> #known).
			('cd' -> #ambiguous).
			('e' -> #known) }.
	self assertCollection: comparison changes second deletion labels hasSameElements: #( 'user a' 'user b' ).
	self assert: comparison changes second deletion label equals: nil.
	self assertRebuilds: comparison
]

{ #category : 'tests' }
YTextComparisonTest >> testTypeInsideFormatting [
	"What is in the new type is written between the two marks around it."

	| last |
	self beginWith: 'one two three'.
	self
		format: 'bold'
		to: true
		from: 1
		to: 13
		in: first.
	self exchange.
	(self textIn: second) insert: (YText from: 'inner') at: 5 attributes: Dictionary new.
	self exchange.
	last := self comparison changes last.
	self assert: last content equals: 'two three'.
	self assert: (last formatting at: 'bold') label equals: 'user a'.
	self assert: (last formatting at: 'bold') client equals: 1
]

{ #category : 'tests' }
YTextComparisonTest >> testUndoAndRedo [
	"What an undo brings back is new text of who undid it, in this copy and in every other one."

	| manager comparison |
	self beginWith: 'abc'.
	manager := YUndoManager on: (self textIn: second).
	(self textIn: second) removeAt: 2.
	manager undo.
	self exchange.
	comparison := self comparison.
	self
		assertCollection: comparison report lines
		hasSameElements: #( 'removed at 2 by user b, written by user a: ''b''' 'added at 2 by user b: ''b''' ).
	self assertRebuilds: comparison.
	manager redo.
	self exchange.
	self assert: self comparison reports: #( 'removed at 2 by user b, written by user a: ''b''' ).
	self assertRebuilds: self comparison
]

{ #category : 'tests' }
YTextComparisonTest >> testUnknown [
	"Nobody told a label for the third client, and nobody recorded what it removed."

	| third span |
	self beginWith: 'abc'.
	third := (self newDocument: 3)
		         applyUpdate: first asUpdate;
		         yourself.
	(self textIn: third)
		removeAt: 1;
		add: 'd'.
	first applyUpdate: third asUpdate.
	self
		assert: self comparison
		reports: #( 'removed at 1 by somebody unknown, written by user a: ''a'''
		   'added at 3 by client 3: ''d''' ).
	span := self comparison changes first.
	self assert: span deletion isUnknown.
	self assert: span deletion explanation equals: 'no label recorded the deletion'.
	self assertRebuilds: self comparison
]

{ #category : 'tests' }
YTextComparisonTest >> testWithoutPeople [

	self beginWith: 'abc'.
	(self textIn: first)
		removeAt: 1;
		add: 'd'.
	self
		assert: (YTextComparison of: (self textIn: first) since: before people: nil)
		reports: #( 'removed at 1 by somebody unknown, written by client 1: ''a'''
		   'added at 3 by client 1: ''d''' )
]

{ #category : 'accessing' }
YTextComparisonTest >> textIn: aDocument [

	^ aDocument getText: 'text'
]
